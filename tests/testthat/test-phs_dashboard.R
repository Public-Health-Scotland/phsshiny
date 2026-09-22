# test-phs_dashboard.R
# Tests for the phs_dashboard content descriptor and its materialisation.

# ==============================================================================
# phs_dashboard constructor
# ==============================================================================

test_that("phs_dashboard creates correct S3 class", {
  d <- phs_dashboard(
    "Surveillance",
    phs_section("KPIs", phs_kpi(title = "A", value = 1))
  )
  expect_s3_class(d, "phs_dashboard")
  expect_s3_class(d, "phs_content")
})

test_that("phs_dashboard stores title, icon, subtitle, id", {
  d <- phs_dashboard("Surveillance",
    phs_section("S", phs_kpi(title = "A", value = 1)),
    icon = "heart-pulse",
    subtitle = "Q4 2025",
    id = "surveillance"
  )
  expect_equal(d$title, "Surveillance")
  expect_equal(d$icon, "heart-pulse")
  expect_equal(d$subtitle, "Q4 2025")
  expect_equal(d$id, "surveillance")
})

test_that("phs_dashboard stores compact_charts (defaults to FALSE)", {
  d_default <- phs_dashboard("X", phs_section("S", phs_kpi(title = "A", value = 1)))
  expect_false(d_default$compact_charts)

  d_compact <- phs_dashboard("X", phs_section("S", phs_kpi(title = "A", value = 1)),
    compact_charts = TRUE
  )
  expect_true(d_compact$compact_charts)
})

test_that("phs_dashboard rejects non-logical compact_charts", {
  expect_error(
    phs_dashboard("X", phs_section("S", phs_kpi(title = "A", value = 1)),
      compact_charts = "yes"
    ),
    "compact_charts"
  )
})

test_that("compact_charts dashboards wrap chart controls in an ARIA disclosure", {
  d <- phs_dashboard("X",
    phs_section(
      "S",
      phs_chart(
        render_func = function(data) plot(1:10),
        data = data.frame(x = 1:10), alt_text = "Test chart",
        show_data_tab = TRUE, title = "T"
      )
    ),
    compact_charts = TRUE
  )
  html <- as.character(materialise(d)$ui)
  # ARIA disclosure pattern: button + hidden panel.
  expect_match(html, "phs-chart-controls-trigger", fixed = TRUE)
  expect_match(html, "phs-chart-controls-panel", fixed = TRUE)
  expect_match(html, "aria-expanded=\"false\"", fixed = TRUE)
  expect_match(html, "aria-controls=", fixed = TRUE)
  expect_match(html, ">Controls<", fixed = TRUE)
  expect_match(html, "phs-chart-filter-caption", fixed = TRUE)
})

test_that("collapsible_controls = FALSE on a chart overrides the dashboard opt-in", {
  d <- phs_dashboard("X",
    phs_section(
      "S",
      phs_chart(
        render_func = function(data) plot(1:10),
        data = data.frame(x = 1:10), alt_text = "Test chart",
        show_data_tab = TRUE, title = "T",
        collapsible_controls = FALSE
      )
    ),
    compact_charts = TRUE
  )
  html <- as.character(materialise(d)$ui)
  expect_false(grepl("phs-chart-controls-trigger", html, fixed = TRUE))
})

test_that("collapsible_controls = TRUE on a chart works without a dashboard", {
  page <- phs_page(
    "P",
    phs_section(
      "S",
      phs_chart(
        render_func = function(data) plot(1:10),
        data = data.frame(x = 1:10), alt_text = "Test chart",
        show_data_tab = TRUE, title = "T",
        collapsible_controls = TRUE
      )
    )
  )
  result <- materialise(page,
    context = list(home_page_id = "home", app_title = "App")
  )
  html <- as.character(result$ui)
  expect_match(html, "phs-chart-controls-trigger", fixed = TRUE)
  expect_match(html, "phs-chart-controls-panel", fixed = TRUE)
})

test_that("phs_dashboard always renders the dashboard grid", {
  d <- phs_dashboard(
    "Surveillance",
    phs_section("S", phs_kpi(title = "A", value = 1))
  )
  html <- as.character(materialise(d)$ui)
  expect_match(html, "phs-dashboard__grid", fixed = TRUE)
  expect_match(html, "data-span=\"12\"", fixed = TRUE)
})

test_that("phs_dashboard rejects invalid id", {
  expect_error(
    phs_dashboard("X",
      phs_section("S", phs_kpi(title = "A", value = 1)),
      id = "Has Spaces"
    )
  )
})

test_that("phs_dashboard rejects non-content children", {
  expect_error(
    phs_dashboard("X", "not a descriptor"),
    "content descriptor"
  )
})

test_that("phs_dashboard rejects bad controls type", {
  expect_error(
    phs_dashboard("X",
      phs_section("S", phs_kpi(title = "A", value = 1)),
      controls = "not a panel"
    ),
    "phs_control_panel"
  )
})


# ==============================================================================
# materialise.phs_dashboard
# ==============================================================================

test_that("materialise.phs_dashboard returns ui + server + page_id", {
  d <- phs_dashboard(
    "Surveillance",
    phs_section("KPIs", phs_kpi(title = "A", value = 1))
  )
  result <- materialise(d)
  expect_named(result, c("ui", "server", "page_id", "route"), ignore.order = TRUE)
  expect_true(inherits(result$ui, "shiny.tag") || is.list(result$ui))
  expect_true(is.null(result$server) || is.function(result$server))
  expect_true(is.character(result$page_id) && nzchar(result$page_id))
  expect_true(is.character(result$route) && nzchar(result$route))
})

test_that("materialise.phs_dashboard places sections on the grid by width", {
  d <- phs_dashboard(
    "Surveillance",
    phs_section("S1", phs_kpi(title = "A", value = 1), width = "two-thirds"),
    phs_section("S2", phs_kpi(title = "B", value = 2), width = "third")
  )
  html <- as.character(materialise(d)$ui)
  expect_match(html, "phs-dashboard__grid", fixed = TRUE)
  # Named widths resolve to integer spans before reaching the DOM
  expect_match(html, "data-span=\"8\"", fixed = TRUE)
  expect_match(html, "data-span=\"4\"", fixed = TRUE)
  expect_match(html, "--phs-span: 8", fixed = TRUE)
})

test_that("phs_dashboard with no widths reads as a vertical stack", {
  # Sections default to width = "full"
  d <- phs_dashboard(
    "Long-form",
    phs_section("S1", phs_kpi(title = "A", value = 1)),
    phs_section("S2", phs_kpi(title = "B", value = 2))
  )
  html <- as.character(materialise(d)$ui)
  expect_match(html, "phs-dashboard__grid", fixed = TRUE)
  # Both sections take the full grid width
  spans <- regmatches(html, gregexpr("data-span=\"[0-9]+\"", html))[[1]]
  expect_true(all(spans == "data-span=\"12\""))
})

test_that("materialise.phs_dashboard emits a <main id='main-content-...'> with one h1", {
  d <- phs_dashboard("Surveillance",
    phs_section("S", phs_kpi(title = "A", value = 1)),
    id = "surveillance"
  )
  html <- as.character(materialise(d)$ui)
  expect_match(html, "id=\"main-content-surveillance\"", fixed = TRUE)
  h1s <- regmatches(html, gregexpr("<h1\\b[^>]*>", html))[[1]]
  expect_length(h1s, 1)
})

test_that("dashboard reuses the page-header chrome (no gradient variant)", {
  d <- phs_dashboard(
    "Surveillance",
    phs_section("S", phs_kpi(title = "A", value = 1))
  )
  html <- as.character(materialise(d, context = list(app_title = "App"))$ui)
  # Same chrome as phs_page so navigation does not visually shift the header
  expect_match(html, "phs-page-header--page", fixed = TRUE)
  expect_false(grepl("phs-page-header--dashboard", html, fixed = TRUE))
})

test_that("section width is ignored outside a bento dashboard", {
  page <- phs_page(
    "Reg",
    phs_section("S", phs_kpi(title = "A", value = 1), width = "two-thirds")
  )
  result <- materialise(page,
    context = list(home_page_id = "home", app_title = "App")
  )
  html <- as.character(result$ui)
  expect_false(grepl("data-span", html, fixed = TRUE))
})

test_that("phs_dashboard accepts subtitle and renders it in header", {
  d <- phs_dashboard("Surveillance",
    phs_section("S", phs_kpi(title = "A", value = 1)),
    subtitle = "Q4 2025"
  )
  html <- as.character(materialise(d, context = list(app_title = "App"))$ui)
  expect_match(html, "Q4 2025", fixed = TRUE)
  expect_match(html, "phs-page-header__subtitle", fixed = TRUE)
})


# ==============================================================================
# Integration with phs_topic and top-level pages list
# ==============================================================================

test_that("phs_topic accepts phs_dashboard children", {
  topic <- phs_topic(
    "Surveillance",
    phs_dashboard(
      "Cardiac",
      phs_section("S", phs_kpi(title = "A", value = 1))
    ),
    phs_dashboard(
      "Stroke",
      phs_section("S", phs_kpi(title = "B", value = 2))
    )
  )
  expect_s3_class(topic$children[[1]], "phs_dashboard")
  expect_s3_class(topic$children[[2]], "phs_dashboard")
})

test_that("phs_data_explorer accepts a phs_dashboard top-level page", {
  expect_no_error({
    phs_data_explorer(
      title = "Explorer",
      pages = list(
        phs_dashboard(
          "Surveillance",
          phs_section("S", phs_kpi(title = "A", value = 1))
        )
      )
    )
  })
})

test_that("phs_publication accepts a phs_dashboard top-level page (cross-mode permissive)", {
  expect_no_error({
    phs_publication(
      title = "Pub",
      home_page = phs_home_page(phs_text("hi")),
      pages = list(
        phs_dashboard(
          "Companion",
          phs_section("S", phs_kpi(title = "A", value = 1))
        )
      )
    )
  })
})

test_that("phs_app rejects phs_dashboard in the home_page slot", {
  expect_error(
    phs_app(
      title = "X",
      type = "publication",
      home_page = phs_dashboard(
        "Bad",
        phs_section("S", phs_kpi(title = "A", value = 1))
      )
    ),
    "phs_page"
  )
})


# ==============================================================================
# resolve_section_width
# ==============================================================================

test_that("named widths resolve to expected spans", {
  expect_equal(resolve_section_width("full"), 12L)
  expect_equal(resolve_section_width("three-quarters"), 9L)
  expect_equal(resolve_section_width("two-thirds"), 8L)
  expect_equal(resolve_section_width("half"), 6L)
  expect_equal(resolve_section_width("third"), 4L)
  expect_equal(resolve_section_width("quarter"), 3L)
})

test_that("integer widths pass through within 1-12", {
  expect_equal(resolve_section_width(1), 1L)
  expect_equal(resolve_section_width(8), 8L)
  expect_equal(resolve_section_width(12), 12L)
})

test_that("unsupported widths are rejected with a clear message", {
  expect_error(resolve_section_width("massive"), "two-thirds")
  expect_error(resolve_section_width(0), "1-12")
  expect_error(resolve_section_width(13), "1-12")
})


# ==============================================================================
# phs_section new behaviours
# ==============================================================================

test_that("phs_section title is now optional and the H2 is omitted when NULL", {
  s <- phs_section(
    layout = "columns", columns = 3,
    phs_kpi(title = "A", value = 1),
    phs_kpi(title = "B", value = 2),
    phs_kpi(title = "C", value = 3)
  )
  expect_null(s$title)

  result <- materialise(s)
  html <- as.character(result$ui)
  expect_false(grepl("phs-section-heading", html, fixed = TRUE))
  expect_match(html, "phs-section--headerless", fixed = TRUE)
})

test_that("phs_section accepts named width and stores resolved span", {
  s <- phs_section("X", phs_kpi(title = "A", value = 1), width = "two-thirds")
  expect_equal(s$span, 8L)
})


# ==============================================================================
# Section layout - rows, columns, grid
# ==============================================================================

# These exercise the GENERIC section layout, so they use non-KPI children:
# an all-KPI section takes the dedicated .phs-kpi-grid path instead.
test_that("layout='columns' emits row-fill grid attributes", {
  s <- phs_section("X",
    layout = "columns", columns = 3,
    phs_text("A"), phs_text("B"), phs_text("C")
  )
  html <- as.character(materialise(s)$ui)
  expect_match(html, "phs-section__layout--columns", fixed = TRUE)
  expect_match(html, 'data-columns="3"', fixed = TRUE)
  expect_match(html, "--phs-flow: row", fixed = TRUE)
})

test_that("layout='rows' always renders as a single column regardless of columns arg", {
  s <- phs_section("X",
    layout = "rows", columns = 3,
    phs_text("1"), phs_text("2"), phs_text("3")
  )
  html <- as.character(materialise(s)$ui)
  expect_match(html, "phs-section__layout--rows", fixed = TRUE)
  expect_match(html, 'data-columns="1"', fixed = TRUE)
  expect_match(html, "--phs-flow: row", fixed = TRUE)
  expect_false(grepl("--phs-rows", html, fixed = TRUE))
})

test_that("layout='grid' emits the auto-fit grid class", {
  s <- phs_section("X",
    layout = "grid", columns = 3,
    phs_text("A"), phs_text("B"), phs_text("C")
  )
  html <- as.character(materialise(s)$ui)
  expect_match(html, "phs-section__layout--grid", fixed = TRUE)
  expect_match(html, 'data-columns="3"', fixed = TRUE)
})
