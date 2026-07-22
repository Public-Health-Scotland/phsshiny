# Tests for phs_control_panel

# ==============================================================================
# phs_control_panel — canonical API (items passed as ...)
# ==============================================================================

test_that("phs_control_panel creates valid descriptor", {
  panel <- phs_control_panel(
    phs_filter_select("board", column = "Board", label = "Board",
                      choices = c("A", "B"), all_option = NULL),
    title = "Filters"
  )

  expect_s3_class(panel, c("phs_control_panel", "phs_descriptor"))
  expect_type(panel$items, "list")
  expect_length(panel$items, 1)
  expect_equal(panel$title, "Filters")
})

test_that("phs_control_panel accepts empty item list", {
  panel <- phs_control_panel(title = "Filters")
  expect_length(panel$items, 0)
  expect_type(panel$items, "list")
})

test_that("phs_control_panel accepts items = list(...) for list-based API", {
  panel <- phs_control_panel(
    items = list(
      phs_filter_select("board", column = "Board", label = "Board",
                        choices = c("A", "B"), all_option = NULL)
    ),
    title = "Filters"
  )
  expect_s3_class(panel, "phs_control_panel")
  expect_length(panel$items, 1)
})

test_that("phs_control_panel errors when both ... and items are supplied", {
  expect_error(
    phs_control_panel(
      phs_filter_select("f1", "Col", "Label", c("A", "B")),
      items = list(phs_filter_select("f2", "Col2", "Label2", c("X", "Y")))
    ),
    "not both"
  )
})

test_that("phs_control_panel validates items", {
  expect_error(
    phs_control_panel(
      "not a filter"
    ),
    "Item 1 must be a filter or switch descriptor"
  )
})

test_that("phs_control_panel accepts multiple filters", {
  panel <- phs_control_panel(
    phs_filter_select("f1", "Col1", "Filter 1", c("A", "B")),
    phs_filter_range("f2", "Col2", "Filter 2", min = 1, max = 10),
    phs_filter_select("f3", "Col3", "Filter 3", c("X", "Y", "Z"),
                      multiple = TRUE, all_option = NULL)
  )

  expect_length(panel$items, 3)
  expect_s3_class(panel$items[[1]], "phs_filter_select")
  expect_s3_class(panel$items[[2]], "phs_filter_range")
  expect_s3_class(panel$items[[3]], "phs_filter_select")
})

test_that("phs_control_panel accepts switches", {
  panel <- phs_control_panel(
    phs_filter_select("f1", "Col", "Label", c("A", "B")),
    phs_switch("metric", "View by", choices = c("Counts" = "c", "Rates" = "r"))
  )
  expect_length(panel$items, 2)
})

test_that("phs_control_panel accepts custom ID", {
  panel <- phs_control_panel(id = "custom_panel_id")
  expect_equal(panel$id, "custom_panel_id")
})

test_that("phs_control_panel validates title", {
  expect_error(
    phs_control_panel(title = 123),
    "must be a character"
  )

  # NULL title is allowed
  panel <- phs_control_panel(title = NULL)
  expect_null(panel$title)
})

test_that("phs_control_panel defaults to mode='instant' and global_controls=TRUE", {
  panel <- phs_control_panel()
  expect_equal(panel$mode, "instant")
  expect_true(panel$global_controls)
})

test_that("phs_control_panel accepts mode='batch'", {
  panel <- phs_control_panel(mode = "batch")
  expect_equal(panel$mode, "batch")
})

test_that("phs_control_panel rejects invalid mode", {
  expect_error(phs_control_panel(mode = "deferred"), "must be one of")
})

test_that("phs_control_panel accepts global_controls=FALSE", {
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B")),
    global_controls = FALSE
  )
  expect_false(panel$global_controls)
})

test_that("phs_control_panel stores global_controls as logical", {
  panel_true  <- phs_control_panel(global_controls = TRUE)
  panel_false <- phs_control_panel(global_controls = FALSE)
  expect_true(is.logical(panel_true$global_controls))
  expect_true(is.logical(panel_false$global_controls))
})

test_that("phs_control_panel rejects non-logical global_controls", {
  expect_error(
    phs_control_panel(global_controls = "yes"),
    "must be TRUE or FALSE"
  )
})

test_that("phs_control_panel rejects 'scope' argument (now absorbed as item, fails validation)", {
  expect_error(
    phs_control_panel(scope = "global"),
    "filter or switch descriptor"
  )
})




# ==============================================================================
# phs_page accepts phs_control_panel via controls parameter
# ==============================================================================

test_that("phs_page accepts phs_control_panel as controls", {
  panel <- phs_control_panel(
    phs_filter_select("f1", "Col", "Label", c("A", "B"))
  )

  page <- phs_page(
    "Test Page",
    controls = panel,
    phs_text("Content")
  )

  expect_s3_class(page, "phs_page")
  expect_s3_class(page$controls, "phs_control_panel")
})

test_that("phs_page accepts phs_control_panel with items list API", {
  panel <- phs_control_panel(
    items = list(phs_filter_select("f1", "Col", "Label", c("A", "B")))
  )
  page <- phs_page("Test Page", controls = panel, phs_text("Content"))
  expect_s3_class(page$controls, "phs_control_panel")
})

test_that("phs_page validates controls parameter", {
  expect_error(
    phs_page(
      "Test Page",
      controls = "not a control panel",
      phs_text("Content")
    ),
    "phs_control_panel"
  )

  # NULL controls is allowed
  page <- phs_page("Test", controls = NULL, phs_text("Content"))
  expect_null(page$controls)

  # FALSE controls is allowed (explicit suppression)
  page_off <- phs_page("Test", controls = FALSE, phs_text("Content"))
  expect_false(page_off$controls)
})


# ==============================================================================
# phs_page: smart control-panel default
# ==============================================================================

test_that("materialise.phs_page renders an implicit panel when globals exist", {
  page <- phs_page("Summary", phs_text("Hi"))  # controls = NULL
  globals <- list(
    phs_filter_select("board", "Board", "NHS Board", c("A", "B"))
  )

  res <- materialise(page, context = list(
    page_index = 1L, global_controls = globals
  ))

  # An implicit panel should render a .phs-control-body wrapper
  rendered <- as.character(res$ui)
  expect_match(rendered, "phs-control-body", fixed = TRUE)
})

test_that("materialise.phs_page omits panel when no globals and no local controls", {
  page <- phs_page("Summary", phs_text("Hi"))  # controls = NULL, no globals
  res  <- materialise(page, context = list(page_index = 1L))
  rendered <- as.character(res$ui)
  expect_false(grepl("phs-control-body", rendered, fixed = TRUE))
})

test_that("materialise.phs_page warns when controls = FALSE hides a live global filter", {
  page <- phs_page(
    "Hospital Activity",
    phs_table(data.frame(board = c("A", "B"), n = 1:2))
  )
  page$controls <- FALSE  # simulate explicit suppression
  globals <- list(
    phs_filter_select("board", "board", "NHS Board", c("A", "B"))
  )

  expect_warning(
    materialise(page, context = list(page_index = 1L, global_controls = globals)),
    "Hospital Activity"
  )
})

test_that("materialise.phs_page does not warn when suppressed page has no filtered data", {
  page <- phs_page("Just Text", phs_text("Narrative"))
  page$controls <- FALSE
  globals <- list(
    phs_filter_select("board", "board", "NHS Board", c("A", "B"))
  )
  expect_warning(
    materialise(page, context = list(page_index = 1L, global_controls = globals)),
    NA
  )
})


# ==============================================================================
# phs_page subtitle parameter
# ==============================================================================

test_that("phs_page subtitle defaults to NULL", {
  page <- phs_page("My Page", phs_text("Content"))
  expect_null(page$subtitle)
})

test_that("phs_page accepts a subtitle string", {
  page <- phs_page("My Page", phs_text("Content"),
                   subtitle = "Quarterly admissions view")
  expect_equal(page$subtitle, "Quarterly admissions view")
})

test_that("phs_page rejects non-character subtitle", {
  expect_error(
    phs_page("My Page", phs_text("Content"), subtitle = 42),
    "subtitle"
  )
})

# ==============================================================================
# Home page + system pages opt out of the control panel by default
# ==============================================================================

test_that("phs_home_page() defaults to controls = FALSE", {
  page <- phs_home_page(phs_text("Welcome"))
  expect_false(page$controls)
})

test_that("phs_home_page() accepts an explicit control panel override", {
  panel <- phs_control_panel(
    phs_filter_select("a", "x", "A", choices = c("one", "two"))
  )
  page <- phs_home_page(phs_text("Welcome"), controls = panel)
  expect_s3_class(page$controls, "phs_control_panel")
})

test_that("phs_home_page() accepts NULL to opt into implicit-panel default", {
  page <- phs_home_page(phs_text("Welcome"), controls = NULL)
  expect_null(page$controls)
})

test_that("system pages always render with no control panel even with global_controls set", {
  # Build an app with global_controls and a compliance / about page; the
  # build pipeline must force `controls = FALSE` on system pages so they
  # never inherit the implicit panel.
  app <- phs_publication(
    title = "Test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Data", phs_text("Hello"))),
    global_controls = list(
      phs_filter_select("board", "board", "Health board",
                        choices = c("Lothian", "GGC"))
    ),
    metadata = list(
      description = "Test description.",
      contact = list(email = "x@phs.scot")
    )
  )
  # Confirm none of the compliance / about <main> regions contain a .phs-control-panel.
  ui_html <- as.character(htmltools::renderTags(app$ui)$html)
  # Compliance pages live inside their own <main id="main-content-{id}">.
  for (page_id in c("about", "accessibility", "privacy", "cookies",
                    "terms", "contact")) {
    pattern <- paste0(
      'id="main-content-', page_id, '"[^>]*>.*?phs-control-panel'
    )
    expect_false(
      grepl(pattern, ui_html, perl = TRUE),
      info = paste("system page", page_id, "must not render a control panel")
    )
  }
})


# ==============================================================================
# Filter parameter tests (phs_table, phs_chart, phs_kpi) — preserved
# ==============================================================================

test_that("phs_table accepts filters parameter", {
  df <- data.frame(x = 1:10, y = letters[1:10])

  table1 <- phs_table(df)
  expect_equal(table1$filters, "all")

  table2 <- phs_table(df, filters = NULL)
  expect_null(table2$filters)

  table3 <- phs_table(df, filters = c("filter1", "filter2"))
  expect_equal(table3$filters, c("filter1", "filter2"))
})

test_that("phs_chart accepts filters parameter", {
  render_func <- function(data) plot(data$x, data$y)
  df <- data.frame(x = 1:10, y = 1:10)

  chart1 <- phs_chart(render_func = render_func, alt_text = "Test chart", data = df)
  expect_equal(chart1$filters, "all")

  chart2 <- phs_chart(render_func = render_func, alt_text = "Test chart", data = df, filters = NULL)
  expect_null(chart2$filters)

  chart3 <- phs_chart(render_func = render_func, alt_text = "Test chart", data = df, filters = c("f1"))
  expect_equal(chart3$filters, "f1")
})

test_that("phs_kpi supports both static and data-driven modes", {
  df <- data.frame(Value = 1:10)

  kpi_static <- phs_kpi(title = "Title", value = 100)
  expect_equal(kpi_static$value, 100)
  expect_null(kpi_static$data)

  kpi_data <- phs_kpi(
    "Title",
    data = df,
    column = "Value",
    calc = "sum",
    format = "number"
  )
  expect_null(kpi_data$value)
  expect_equal(kpi_data$data, df)
  expect_equal(kpi_data$column, "Value")
  expect_equal(kpi_data$calc, "sum")
})
