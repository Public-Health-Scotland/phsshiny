# test-routing.R
# Tests for navigation ID generation and routing infrastructure

# ==============================================================================
# generate_nav_id — slugification
# ==============================================================================

test_that("generate_nav_id converts title to lowercase slug", {
  expect_equal(generate_nav_id("Vaccination Uptake"), "vaccination-uptake")
})

test_that("generate_nav_id handles underscores", {
  expect_equal(generate_nav_id("my_page_title"), "my-page-title")
})

test_that("generate_nav_id strips special characters", {
  expect_equal(generate_nav_id("Cases (2024)"), "cases-2024")
})

test_that("generate_nav_id collapses consecutive hyphens", {
  expect_equal(generate_nav_id("A -- B"), "a-b")
})

test_that("generate_nav_id trims leading and trailing hyphens", {
  expect_equal(generate_nav_id(" -hello- "), "hello")
})

test_that("generate_nav_id handles mixed whitespace", {
  expect_equal(generate_nav_id("Tab\tName  Here"), "tab-name-here")
})

test_that("generate_nav_id creates id-safe hierarchical ID with parent", {
  expect_equal(
    generate_nav_id("Flu", parent = "vaccination-uptake"),
    "vaccination-uptake__flu"
  )
})

test_that("generate_nav_id never contains a slash", {
  expect_false(grepl("/", generate_nav_id("Flu", parent = "vaccination-uptake")))
})

test_that("generate_route_path keeps the slash hierarchy for URLs", {
  expect_equal(
    generate_route_path("Flu", parent = "vaccination-uptake"),
    "vaccination-uptake/flu"
  )
  expect_equal(generate_route_path("Summary", parent = NULL), "summary")
})

test_that("generate_nav_id ignores NULL parent", {
  expect_equal(generate_nav_id("Summary", parent = NULL), "summary")
})

test_that("generate_nav_id ignores empty string parent", {
  expect_equal(generate_nav_id("Summary", parent = ""), "summary")
})


# ==============================================================================
# materialise.phs_page — page_id in result
# ==============================================================================

test_that("materialise.phs_page returns page_id in result", {
  page <- phs_page("Test Page", phs_text("Hello"))
  result <- materialise(page, context = list(page_index = 1L))
  expect_true("page_id" %in% names(result))
  expect_equal(result$page_id, "test-page")
})

test_that("materialise.phs_page uses provided id", {
  page <- phs_page("Test Page", phs_text("Hello"), id = "custom-id")
  result <- materialise(page, context = list(page_index = 1L))
  expect_equal(result$page_id, "custom-id")
})

test_that("materialise.phs_page uses parent_id for hierarchical IDs", {
  page <- phs_page("Flu", phs_text("Hello"))
  result <- materialise(
    page,
    context = list(page_index = 1L, parent_id = "vaccination-uptake")
  )
  expect_equal(result$page_id, "vaccination-uptake__flu")
})

test_that("materialise.phs_page derives the URL route from parent_route", {
  page <- phs_page("Flu", phs_text("Hello"))
  result <- materialise(
    page,
    context = list(
      page_index = 1L,
      parent_id = "vaccination-uptake",
      parent_route = "vaccination-uptake"
    )
  )
  expect_equal(result$page_id, "vaccination-uptake__flu")
  expect_equal(result$route, "vaccination-uptake/flu")
})

test_that("materialise.phs_page still returns ui and server", {
  page <- phs_page("Test", phs_text("Hello"))
  result <- materialise(page, context = list(page_index = 1L))
  expect_true("ui" %in% names(result))
  expect_true("server" %in% names(result))
})


# ==============================================================================
# Route constant consistency
# ==============================================================================

test_that("compliance page IDs match route constants", {
  acc_page <- compliance_accessibility_page()
  priv_page <- compliance_privacy_page()

  expect_equal(acc_page$id, PAGE_ID_ACCESSIBILITY)
  expect_equal(priv_page$id, PAGE_ID_PRIVACY)
})

test_that("about page IDs match route constants", {
  about_pg <- about_app_page(
    metadata = list(description = "test")
  )
  expect_equal(about_pg$id, PAGE_ID_ABOUT)

  data_pg <- about_data_page(
    metadata = list(data_sources = "test source")
  )
  expect_equal(data_pg$id, PAGE_ID_DATA)

  stats_pg <- about_statistics_page(
    metadata = list(statistics_description = "test")
  )
  expect_equal(stats_pg$id, PAGE_ID_STATISTICS)
})

test_that("home page ID matches route constant", {
  home <- phs_home_page(phs_text("Welcome"))
  expect_equal(home$id, PAGE_ID_HOME)
})


# ==============================================================================
# Router dependency
# ==============================================================================

test_that("phs_router_dependency returns valid htmlDependency", {
  dep <- phs_router_dependency()
  expect_s3_class(dep, "html_dependency")
  expect_equal(dep$name, "phs-router")
  expect_null(dep$head) # no registry supplied -> no inline script

  # Verify JS file exists in package
  js_path <- system.file(
    "www/js/phs-router.js",
    package = "phsshiny"
  )
  expect_true(nzchar(js_path))
})

test_that("phs_router_dependency embeds the route registry as JSON", {
  dep <- phs_router_dependency(list(
    "vaccination-uptake__flu" = "vaccination-uptake/flu"
  ))
  expect_match(dep$head, "phs-route-registry")
  expect_match(dep$head, "vaccination-uptake/flu", fixed = TRUE)
  expect_match(dep$head, "vaccination-uptake__flu", fixed = TRUE)
})

test_that("phs_router_dependency emits an empty object for an empty registry", {
  dep <- phs_router_dependency(list())
  expect_match(dep$head, "{}", fixed = TRUE)
})


# ==============================================================================
# Route registry + id / route decoupling
# ==============================================================================

test_that("build_route_registry maps id-safe page ids to slash routes", {
  topic <- phs_topic(
    "Vaccination Uptake",
    phs_page("Flu", phs_text("x"))
  )
  res <- materialise(topic, context = list(page_index = 1L))
  reg <- build_route_registry(list(res))

  expect_equal(reg[["vaccination-uptake__flu"]], "vaccination-uptake/flu")
  # Registry keys are page ids -- never contain a slash.
  expect_false(any(grepl("/", names(reg))))
})

test_that("build_route_registry skips topics and keeps explicit-id routes flat", {
  page <- phs_page("Summary", phs_text("x"), id = "summary")
  res <- materialise(page, context = list(page_index = 1L))
  reg <- build_route_registry(list(res))
  # Explicit id -> route defaults to the id (URL unchanged from before).
  expect_equal(reg[["summary"]], "summary")
})

test_that("a nested topic+page+control panel+table emits no slash in any id", {
  topic <- phs_topic(
    "Vaccination Uptake",
    phs_page("Flu",
      phs_section("S", phs_table(data.frame(a = 1:3))),
      controls = phs_control_panel(
        phs_filter_select(column = "a", label = "A", choices = c("1", "2"))
      )
    )
  )
  res <- materialise(topic, context = list(page_index = 1L))
  child <- res$child_pages[[1]]
  html <- as.character(htmltools::renderTags(child$ui)$html)

  ids <- regmatches(html, gregexpr('id="[^"]*"', html))[[1]]
  expect_gt(length(ids), 0)
  expect_false(any(grepl("/", ids)))
})

# ------------------------------------------------------------------------------
# resolve_entry_page(): the URL hash a session opened on, as a page id
# ------------------------------------------------------------------------------

entry_registry <- list(
  home = "home",
  two = "two",
  topic__page = "topic/page",
  health_board = "health-board"
)

test_that("resolve_entry_page maps a route to its page id", {
  expect_equal(resolve_entry_page("#/two", entry_registry), "two")
  expect_equal(resolve_entry_page("#/topic/page", entry_registry), "topic__page")
})

test_that("resolve_entry_page ignores query parameters and a section anchor", {
  expect_equal(resolve_entry_page("#/two?year=2024", entry_registry), "two")
  expect_equal(resolve_entry_page("#/two#trends", entry_registry), "two")
  expect_equal(resolve_entry_page("#/two?year=2024#trends", entry_registry), "two")
})

test_that("resolve_entry_page decodes a percent-encoded route", {
  expect_equal(resolve_entry_page("#/health%2Dboard", entry_registry), "health_board")
})

test_that("resolve_entry_page accepts a bare page id in a hand-built link", {
  expect_equal(resolve_entry_page("#/topic__page", entry_registry), "topic__page")
})

test_that("resolve_entry_page falls back to the first page", {
  expect_equal(resolve_entry_page("", entry_registry), "home")
  expect_equal(resolve_entry_page("#", entry_registry), "home")
  expect_equal(resolve_entry_page(NULL, entry_registry), "home")
  expect_equal(resolve_entry_page("#/nope", entry_registry), "home")
  expect_equal(resolve_entry_page("#two", entry_registry), "home")
  expect_equal(resolve_entry_page("#mockhash", entry_registry), "home")
})

test_that("resolve_entry_page returns NULL for an empty registry", {
  expect_null(resolve_entry_page("#/two", list()))
})

test_that("resolve_entry_page survives a hash the decoder cannot handle", {
  expect_equal(resolve_entry_page("#/a%00b", entry_registry), "home")
  expect_no_warning(resolve_entry_page("#/a%ZZ", entry_registry))
  expect_equal(resolve_entry_page("#/100%", entry_registry), "home")
})
