# Tests for phs_filter_panel descriptor and filter binding

test_that("phs_filter_panel creates valid descriptor", {
  panel <- phs_filter_panel(
    filters = list(
      phs_filter_select("board", column = "Board", label = "Board",
                        choices = c("A", "B"), all_option = NULL)
    ),
    title = "Filters",
    open = FALSE
  )

  expect_s3_class(panel, c("phs_filter_panel", "phs_descriptor"))
  expect_type(panel$filters, "list")
  expect_length(panel$filters, 1)
  expect_equal(panel$title, "Filters")
  expect_false(panel$open)
})

test_that("phs_filter_panel accepts open = TRUE", {
  panel <- phs_filter_panel(filters = list(), open = TRUE)
  expect_true(panel$open)
})

test_that("phs_filter_panel validates inputs", {
  expect_error(
    phs_filter_panel(
      filters = "not a list"  # Invalid
    ),
    "Filter 1 must be a filter descriptor"
  )

  expect_error(
    phs_filter_panel(
      filters = list(
        phs_filter_select("f1", "Col", "Label", c("A", "B")),
        "not a filter"  # Invalid: not a filter descriptor
      )
    ),
    "Filter 2 must be a filter descriptor"
  )
})

test_that("phs_filter_panel accepts multiple filters", {
  panel <- phs_filter_panel(
    filters = list(
      phs_filter_select("f1", "Col1", "Filter 1", c("A", "B")),
      phs_filter_range("f2", "Col2", "Filter 2", min = 1, max = 10),
      phs_filter_checkbox_group("f3", "Col3", "Filter 3", c("X", "Y", "Z"))
    )
  )

  expect_length(panel$filters, 3)
  expect_s3_class(panel$filters[[1]], "phs_filter_select")
  expect_s3_class(panel$filters[[2]], "phs_filter_range")
  expect_s3_class(panel$filters[[3]], "phs_filter_checkbox_group")
})

test_that("phs_filter_panel accepts empty filters list", {
  panel <- phs_filter_panel(
    filters = list(),
    title = "Filters"
  )

  expect_length(panel$filters, 0)
  expect_type(panel$filters, "list")
})

test_that("phs_filter_panel accepts additional content", {
  panel <- phs_filter_panel(
    filters = list(),
    shiny::div("Additional content"),
    shiny::actionButton("btn", "Action")
  )

  expect_s3_class(panel, "phs_filter_panel")
})

test_that("phs_filter_panel auto-generates ID if not provided", {
  panel <- phs_filter_panel(filters = list())
  expect_null(panel$id)  # ID is NULL, will be generated during materialisation
})

test_that("phs_filter_panel accepts custom ID", {
  panel <- phs_filter_panel(
    filters = list(),
    id = "custom_panel_id"
  )

  expect_equal(panel$id, "custom_panel_id")
})

test_that("phs_filter_panel validates title", {
  expect_error(
    phs_filter_panel(
      filters = list(),
      title = 123  # Invalid: not character
    ),
    "must be a character"
  )

  # NULL title is allowed
  panel <- phs_filter_panel(
    filters = list(),
    title = NULL
  )
  expect_null(panel$title)
})

# ==============================================================================
# phs_page accepts phs_filter_panel via filters parameter
# ==============================================================================

test_that("phs_page accepts phs_filter_panel as filters", {
  panel <- phs_filter_panel(
    filters = list(
      phs_filter_select("f1", "Col", "Label", c("A", "B"))
    )
  )

  page <- phs_page(
    "Test Page",
    filters = panel,
    phs_text("Content")
  )

  expect_s3_class(page, "phs_page")
  expect_s3_class(page$filters, "phs_filter_panel")
})

test_that("phs_page validates filters parameter", {
  expect_error(
    phs_page(
      "Test Page",
      filters = "not a filter panel",  # Invalid
      phs_text("Content")
    ),
    "must be a phs_filter_panel descriptor"
  )

  # NULL filters is allowed
  page <- phs_page("Test", filters = NULL, phs_text("Content"))
  expect_null(page$filters)
})

# ==============================================================================
# phs_page heading parameter
# ==============================================================================

test_that("phs_page heading=NULL defaults to title", {
  page <- phs_page("My Page", phs_text("Content"))
  expect_null(page$heading)  # NULL = use title in materialise
})

test_that("phs_page accepts custom heading string", {
  page <- phs_page("My Page", phs_text("Content"), heading = "Custom Heading")
  expect_equal(page$heading, "Custom Heading")
})

test_that("phs_page accepts heading=FALSE to suppress H1", {
  page <- phs_page("My Page", phs_text("Content"), heading = FALSE)
  expect_false(page$heading)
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

  chart1 <- phs_chart(render_func, data = df)
  expect_equal(chart1$filters, "all")

  chart2 <- phs_chart(render_func, data = df, filters = NULL)
  expect_null(chart2$filters)

  chart3 <- phs_chart(render_func, data = df, filters = c("f1"))
  expect_equal(chart3$filters, "f1")
})

test_that("phs_kpi supports both static and data-driven modes", {
  df <- data.frame(Value = 1:10)

  kpi_static <- phs_kpi("Title", value = 100)
  expect_equal(kpi_static$value, 100)
  expect_null(kpi_static$data)

  kpi_data <- phs_kpi(
    "Title",
    data = df,
    column = "Value",
    agg = "sum",
    format = "number"
  )
  expect_null(kpi_data$value)
  expect_equal(kpi_data$data, df)
  expect_equal(kpi_data$column, "Value")
  expect_equal(kpi_data$agg, "sum")
})
