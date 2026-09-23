# The page grid places the header, the contents list, the content and the
# filter sidebar, and a page without filters keeps the full width.

render_html <- function(tag) as.character(htmltools::renderTags(tag)$html)

test_that("a page with filters and a contents list uses all three areas", {
  page <- phs_page("Trends", toc = TRUE,
    controls = phs_control_panel(phs_filter_select("b", "b", "Board", c("A", "B"))),
    phs_section("One", phs_text("x"))
  )
  html <- render_html(materialise(page, context = list(content_page_count = 2L))$ui)
  expect_match(html, "phs-page-grid phs-page-grid--toc phs-page-grid--filters", fixed = TRUE)
  expect_match(html, "data-phs-toc-wide=\"1400\"", fixed = TRUE)
  header_at <- regexpr("phs-page-header", html)[1]
  main_at <- regexpr("<main", html)[1]
  aside_at <- regexpr("phs-filter-sidebar\"", html)[1]
  expect_true(header_at < main_at && main_at < aside_at)
  expect_match(html, "phs-filter-drawer-toggle", fixed = TRUE)
})

test_that("a page with a contents list and no filters has no sidebar column", {
  page <- phs_page("Trends", toc = TRUE, phs_section("One", phs_text("x")))
  html <- render_html(materialise(page)$ui)
  expect_match(html, "phs-page-grid phs-page-grid--toc\"", fixed = TRUE)
  expect_match(html, "data-phs-toc-wide=\"992\"", fixed = TRUE)
  expect_no_match(html, "phs-filter-sidebar", fixed = TRUE)
})

test_that("a page with filters and no contents list uses the grid with only the filters modifier", {
  page <- phs_page("Trends",
    controls = phs_control_panel(phs_filter_select("b", "b", "Board", c("A", "B"))),
    phs_section("One", phs_text("x"))
  )
  html <- render_html(materialise(page, context = list(content_page_count = 2L))$ui)
  expect_match(html, "phs-page-grid phs-page-grid--filters\"", fixed = TRUE)
  expect_no_match(html, "phs-page-grid--toc", fixed = TRUE)
  expect_match(html, "data-phs-toc-wide=\"1400\"", fixed = TRUE)
})

test_that("a plain page keeps its header inside main", {
  html <- render_html(materialise(phs_page("Plain", phs_text("x")))$ui)
  expect_no_match(html, "phs-page-grid", fixed = TRUE)
  expect_match(html, "<main[^>]*>\\s*<header", perl = TRUE)
})

test_that("a dashboard with filters uses the grid with a sidebar", {
  dash <- phs_dashboard("Overview",
    controls = phs_control_panel(phs_filter_select("b", "b", "Board", c("A", "B"))),
    phs_section("One", phs_text("x"))
  )
  html <- render_html(materialise(dash, context = list(content_page_count = 2L))$ui)
  expect_match(html, "phs-page-grid phs-page-grid--filters", fixed = TRUE)
  expect_match(html, "phs-main-content phs-dashboard", fixed = TRUE)
})

test_that("the sidebar body is a size container for its filters", {
  scss_dir <- system.file("sass", package = "phsshiny")
  if (!nzchar(scss_dir)) scss_dir <- "../../inst/sass"
  scss <- paste(readLines(file.path(scss_dir, "components", "_filter-sidebar.scss")), collapse = "\n")
  expect_match(scss, "container-type: inline-size", fixed = TRUE)
})
