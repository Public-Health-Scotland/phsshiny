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

test_that("generate_nav_id creates hierarchical ID with parent", {
  expect_equal(
    generate_nav_id("Flu", parent = "vaccination-uptake"),
    "vaccination-uptake/flu"
  )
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

test_that("materialise.phs_page uses analyst-provided id", {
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
  expect_equal(result$page_id, "vaccination-uptake/flu")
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

  # Verify JS file exists in package
  js_path <- system.file(
    "www/js/phs-router.js", package = "phsshiny"
  )
  expect_true(nzchar(js_path))
})
