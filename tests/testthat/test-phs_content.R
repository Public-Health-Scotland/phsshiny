# test-phs_content.R
# Tests for content descriptor constructors

# ==============================================================================
# phs_page
# ==============================================================================

test_that("phs_page creates correct S3 class", {
  page <- phs_page("Summary", phs_text("Hello"))
  expect_s3_class(page, "phs_page")
  expect_s3_class(page, "phs_content")
})

test_that("phs_page stores title and children", {
  text1 <- phs_text("Hello")
  text2 <- phs_text("World")
  page <- phs_page("My Page", text1, text2)

  expect_equal(page$title, "My Page")
  expect_length(page$children, 2)
  expect_s3_class(page$children[[1]], "phs_text")
  expect_s3_class(page$children[[2]], "phs_text")
})

test_that("phs_page stores optional icon and id", {
  page <- phs_page("Summary", icon = "house", id = "summary-page")
  expect_equal(page$icon, "house")
  expect_equal(page$id, "summary-page")
})

test_that("phs_page allows NULL icon and id", {
  page <- phs_page("Summary")
  expect_null(page$icon)
  expect_null(page$id)
  expect_length(page$children, 0)
})

test_that("phs_page rejects non-string title", {
  expect_error(phs_page(123), "title")
  expect_error(phs_page(NULL), "title")
  expect_error(phs_page(TRUE), "title")
})

test_that("phs_page rejects non-phs_content children", {
  expect_error(
    phs_page("Summary", "not a descriptor"),
    "content descriptor"
  )
  expect_error(
    phs_page("Summary", list(a = 1)),
    "content descriptor"
  )
})

test_that("phs_page rejects invalid id", {
  expect_error(phs_page("Summary", id = "123-bad"), "id")
})

test_that("phs_page accepts nested sections", {
  page <- phs_page(
    "Summary",
    phs_section("Section 1", phs_text("Hello")),
    phs_section("Section 2", phs_text("World"))
  )
  expect_length(page$children, 2)
  expect_s3_class(page$children[[1]], "phs_section")
})


# ==============================================================================
# phs_section
# ==============================================================================

test_that("phs_section creates correct S3 class", {
  section <- phs_section("Key Findings")
  expect_s3_class(section, "phs_section")
  expect_s3_class(section, "phs_content")
})

test_that("phs_section stores title and defaults", {
  section <- phs_section("Key Findings")
  expect_equal(section$title, "Key Findings")
  expect_equal(section$layout, "rows")
  # columns defaults to 1 for "rows" layout (single vertical stack)
  # "columns" + "grid" layouts default to 2
  expect_equal(section$columns, 1L)
  expect_length(section$children, 0)
})

test_that("phs_section infers columns from layout when not specified", {
  expect_equal(phs_section("X", layout = "rows")$columns, 1L)
  expect_equal(phs_section("X", layout = "columns")$columns, 2L)
  expect_equal(phs_section("X", layout = "grid")$columns, 2L)
})

test_that("phs_section honours an explicit columns value", {
  expect_equal(phs_section("X", layout = "rows", columns = 3)$columns, 3L)
  expect_equal(phs_section("X", layout = "columns", columns = 4)$columns, 4L)
})

test_that("phs_section stores children", {
  section <- phs_section(
    "KPIs",
    phs_kpi(title = "A", value = 100),
    phs_kpi(title = "B", value = 200)
  )
  expect_length(section$children, 2)
})

test_that("phs_section accepts different layouts", {
  s1 <- phs_section("A", layout = "rows")
  s2 <- phs_section("B", layout = "columns")
  s3 <- phs_section("C", layout = "grid")
  expect_equal(s1$layout, "rows")
  expect_equal(s2$layout, "columns")
  expect_equal(s3$layout, "grid")
})

test_that("phs_section rejects invalid layout", {
  expect_error(phs_section("A", layout = "invalid"), "layout")
})

test_that("phs_section validates columns range", {
  expect_error(phs_section("A", columns = 0), "columns")
  expect_error(phs_section("A", columns = 5), "columns")
  s <- phs_section("A", columns = 3)
  expect_equal(s$columns, 3L)
})

test_that("phs_section accepts NULL title (layout-only section)", {
  s <- phs_section(layout = "columns", phs_kpi(title = "A", value = 1))
  expect_null(s$title)
})

test_that("phs_section rejects non-string title", {
  expect_error(phs_section(123), "title")
})

test_that("phs_section columns stored as integer", {
  s <- phs_section("A", columns = 2.0)
  expect_type(s$columns, "integer")
})

test_that("phs_section stores description", {
  s <- phs_section("Key Findings", description = "A summary of results")
  expect_equal(s$description, "A summary of results")
})

test_that("phs_section description defaults to NULL", {
  s <- phs_section("Key Findings")
  expect_null(s$description)
})

test_that("phs_section validates description type", {
  expect_error(phs_section("A", description = 123), "description")
})


# ==============================================================================
# phs_kpi
# ==============================================================================

test_that("phs_kpi creates correct S3 class", {
  kpi <- phs_kpi(title = "Cases", value = 1234)
  expect_s3_class(kpi, "phs_kpi")
  expect_s3_class(kpi, "phs_content")
})

test_that("phs_kpi stores all fields", {
  kpi <- phs_kpi(
    title = "Cases", value = 1234,
    subtitle = "per 100k",
    tag = "Scotland 2025",
    trend = "+5%",
    trend_val = "negative",
    icon = "activity"
  )
  expect_equal(kpi$title, "Cases")
  expect_equal(kpi$value, 1234)
  expect_equal(kpi$subtitle, "per 100k")
  expect_equal(kpi$tag, "Scotland 2025")
  expect_equal(kpi$trend, "+5%")
  expect_equal(kpi$trend_val, "negative")
  expect_equal(kpi$icon, "activity")
})

test_that("phs_kpi accepts character value", {
  kpi <- phs_kpi(title = "Wait time", value = "4.2 weeks")
  expect_equal(kpi$value, "4.2 weeks")
})

test_that("phs_kpi allows NULL optional fields", {
  kpi <- phs_kpi(title = "X", value = 1)
  expect_null(kpi$subtitle)
  expect_null(kpi$tag)
  expect_null(kpi$trend)
  expect_null(kpi$trend_label)
  expect_null(kpi$icon)
})

test_that("phs_kpi rejects NULL value", {
  expect_error(phs_kpi(title = "X"), "value")
})

test_that("phs_kpi rejects invalid trend_val", {
  expect_error(phs_kpi(title = "X", value = 1, trend_val = "rainbow"), "trend_val")
})

test_that("phs_kpi accepts all valid trend_val values", {
  for (v in c("positive", "negative", "neutral")) {
    kpi <- phs_kpi(title = "X", value = 1, trend_val = v)
    expect_equal(kpi$trend_val, v)
  }
})

test_that("phs_kpi carries a subclass for its shape", {
  static <- phs_kpi(title = "X", value = 1)
  driven <- phs_kpi(data.frame(n = 1:3), column = "n", calc = "sum", title = "Y")
  expect_s3_class(static, "phs_kpi_static")
  expect_s3_class(static, "phs_kpi")
  expect_s3_class(driven, "phs_kpi_data")
  expect_s3_class(driven, "phs_kpi")
  expect_false(inherits(static, "phs_kpi_data"))
  expect_false(inherits(driven, "phs_kpi_static"))
})

test_that("phs_kpi rejects a value that is not a single element", {
  expect_error(phs_kpi(title = "X", value = c(1, 2)), "value")
  expect_error(phs_kpi(title = "X", value = character(0)), "value")
})

test_that("phs_kpi accepts calc = median", {
  kpi <- phs_kpi(data.frame(n = 1:3), column = "n", calc = "median", title = "M")
  expect_equal(kpi$calc, "median")
})

test_that("phs_kpi rejects controls on a static card", {
  panel <- phs_control_panel(phs_switch(
    id = "m", label = "Mode",
    choices = c("a", "b")
  ))
  expect_error(
    phs_kpi(title = "X", value = 1, controls = panel),
    "static"
  )
})

test_that("a data-driven KPI accepts controls", {
  panel <- phs_control_panel(phs_switch(
    id = "m", label = "Mode",
    choices = c("a", "b")
  ))
  kpi <- phs_kpi(data.frame(n = 1:3),
    column = "n", calc = "sum",
    title = "Y", controls = panel
  )
  expect_s3_class(kpi$controls, "phs_control_panel")
})


# ==============================================================================
# phs_table
# ==============================================================================

test_that("phs_table creates correct S3 class", {
  tbl <- phs_table(mtcars)
  expect_s3_class(tbl, "phs_table")
  expect_s3_class(tbl, "phs_content")
})

test_that("phs_table stores data.frame", {
  tbl <- phs_table(mtcars)
  expect_true(is.data.frame(tbl$data))
  expect_equal(nrow(tbl$data), 32)
})

test_that("phs_table stores all fields", {
  tbl <- phs_table(
    mtcars,
    caption = "Motor Trend Data",
    download = FALSE,
    metadata = list(source = "R datasets"),
    page_length = 25
  )
  expect_equal(tbl$caption, "Motor Trend Data")
  expect_false(tbl$download)
  expect_equal(tbl$metadata$source, "R datasets")
  expect_equal(tbl$page_length, 25L)
})

test_that("phs_table defaults", {
  tbl <- phs_table(data.frame(x = 1))
  expect_null(tbl$caption)
  expect_true(tbl$download)
  expect_null(tbl$metadata)
  expect_equal(tbl$page_length, 10L)
})

test_that("phs_table accepts function for data", {
  fn <- function() data.frame(x = 1:10)
  tbl <- phs_table(fn)
  expect_true(is.function(tbl$data))
})

test_that("phs_table rejects a shape that is not data", {
  # A string gets its own message, because the name of a declaration is a
  # plausible mistake and the fix is to pass the declaration itself.
  expect_error(phs_table("not data"), "phs_data")
  expect_error(phs_table(123), "must be a data frame")
  expect_error(phs_table(list(a = 1)), "must be a data frame")
})

test_that("phs_table rejects invalid download", {
  expect_error(phs_table(mtcars, download = "yes"), "download")
})

test_that("phs_table rejects invalid page_length", {
  expect_error(phs_table(mtcars, page_length = 0), "page_length")
  expect_error(phs_table(mtcars, page_length = -1), "page_length")
})

test_that("phs_table page_length stored as integer", {
  tbl <- phs_table(mtcars, page_length = 15.0)
  expect_type(tbl$page_length, "integer")
})


# ==============================================================================
# phs_chart
# ==============================================================================

chart_df <- data.frame(x = 1:10, y = (1:10)^2)
draw <- function(data) plot(data$x, data$y)

test_that("phs_chart creates correct S3 class", {
  chart <- phs_chart(chart_df, draw, alt_text = "A line chart")
  expect_s3_class(chart, "phs_chart")
  expect_s3_class(chart, "phs_content")
})

test_that("phs_chart takes data first and the drawing function second", {
  chart <- phs_chart(chart_df, draw, alt_text = "A line chart")
  expect_equal(chart$data, chart_df)
  expect_equal(chart$render_func, draw)
})

test_that("phs_chart stores all fields", {
  chart <- phs_chart(
    chart_df, draw,
    title = "My Chart",
    alt_text = "A line chart",
    engine = "plotly",
    height = "500px"
  )
  expect_equal(chart$render_func, draw)
  expect_equal(chart$title, "My Chart")
  expect_equal(chart$alt_text, "A line chart")
  expect_equal(chart$engine, "plotly")
  expect_equal(chart$height, "500px")
})

test_that("phs_chart defaults", {
  chart <- phs_chart(chart_df, draw, alt_text = "A line chart")
  expect_null(chart$title)
  expect_equal(chart$engine, "plot")
  expect_equal(chart$height, "400px")
  expect_true(chart$show_data_tab)
  expect_null(chart$collapsible_controls)
})

test_that("phs_chart accepts and stores collapsible_controls", {
  chart_t <- phs_chart(chart_df, draw, alt_text = "A", collapsible_controls = TRUE)
  chart_f <- phs_chart(chart_df, draw, alt_text = "A", collapsible_controls = FALSE)
  expect_true(chart_t$collapsible_controls)
  expect_false(chart_f$collapsible_controls)
})

test_that("phs_chart rejects non-logical collapsible_controls", {
  expect_error(
    phs_chart(chart_df, draw, alt_text = "A", collapsible_controls = "yes"),
    "collapsible_controls"
  )
})

test_that("phs_chart rejects non-function render_func", {
  expect_error(phs_chart(chart_df, "not a function", alt_text = "A"), "render_func")
  expect_error(phs_chart(chart_df, 123, alt_text = "A"), "render_func")
})

test_that("phs_chart rejects an invalid engine", {
  expect_error(
    phs_chart(chart_df, draw, alt_text = "A", engine = "d3"),
    "engine"
  )
})


# --- data is required -------------------------------------------------------

test_that("phs_chart requires data", {
  expect_error(phs_chart(), "`data` is required")
})

test_that("phs_chart points a lone drawing function at phs_custom", {
  # `data` accepts a function for reactive sources, so a drawing function
  # passed on its own would otherwise bind silently to `data`.
  expect_error(phs_chart(function(data) plot(data)), "phs_custom")
})

test_that("phs_chart rejects invalid data types", {
  expect_error(phs_chart("not a data frame", draw, alt_text = "A"), "phs_data")
  expect_error(phs_chart(123, draw, alt_text = "A"), "`data` must be")
})

test_that("phs_chart accepts data as a function", {
  data_fn <- function() chart_df
  chart <- phs_chart(data_fn, draw, alt_text = "A", show_data_tab = TRUE)
  expect_equal(chart$data, data_fn)
})

test_that("phs_chart accepts show_data_tab", {
  chart <- phs_chart(chart_df, draw, alt_text = "A", show_data_tab = TRUE)
  expect_true(chart$show_data_tab)
  expect_s3_class(chart$data, "data.frame")
})

test_that("phs_chart requires alt_text", {
  expect_error(phs_chart(chart_df, draw), "`alt_text` is required")
})

test_that("phs_chart accepts NA alt_text for a decorative chart", {
  chart <- phs_chart(chart_df, draw, alt_text = NA)
  expect_true(is.na(chart$alt_text))
})

test_that("phs_chart rejects a non-string alt_text", {
  expect_error(phs_chart(chart_df, draw, alt_text = 123), "alt_text")
})


# ==============================================================================
# phs_text
# ==============================================================================

test_that("phs_text creates correct S3 class", {
  txt <- phs_text("Hello world")
  expect_s3_class(txt, "phs_text")
  expect_s3_class(txt, "phs_content")
})

test_that("phs_text stores inline content", {
  txt <- phs_text("Some **markdown** text")
  expect_equal(txt$content, "Some **markdown** text")
})

test_that("phs_text rejects non-string content", {
  expect_error(phs_text(123), "Piece 1")
  expect_error(phs_text(NULL), "Piece 1")
})


# ==============================================================================
# phs_custom
# ==============================================================================

test_that("phs_custom creates correct S3 class", {
  custom <- phs_custom(ui = htmltools::tags$div("Hello"))
  expect_s3_class(custom, "phs_custom")
  expect_s3_class(custom, "phs_content")
})

test_that("phs_custom stores ui and server", {
  ui <- htmltools::tags$div("Hello")
  server_fn <- function(input, output, session) NULL
  custom <- phs_custom(ui = ui, server = server_fn)
  expect_equal(custom$ui, ui)
  expect_equal(custom$server, server_fn)
})

test_that("phs_custom allows NULL server", {
  custom <- phs_custom(ui = htmltools::tags$div("Hello"))
  expect_null(custom$server)
})

test_that("phs_custom rejects non-function server", {
  expect_error(
    phs_custom(ui = "Hello", server = "not a function"),
    "server"
  )
})

test_that("phs_custom holds a data declaration and its metadata", {
  # The framework never reads these. They exist so a dataset shown by
  # hand-written server code is still visible when the app is built.
  declaration <- phs_data("Admissions", data.frame(n = 1:2))
  record <- phs_data_metadata(title = "Admissions")
  custom <- phs_custom(
    ui = htmltools::tags$div("Hello"),
    data = declaration,
    metadata = record
  )
  expect_identical(custom$data, declaration)
  expect_identical(custom$metadata, record)
})

test_that("phs_custom rejects metadata that is not a phs_data_metadata record", {
  expect_error(
    phs_custom(ui = htmltools::tags$div("Hello"), metadata = list(title = "x")),
    "phs_data_metadata"
  )
})


# ==============================================================================
# print method
# ==============================================================================

test_that("print.phs_content produces output", {
  page <- phs_page("Summary", phs_text("Hi"), phs_text("There"))
  output <- capture.output(print(page))
  expect_true(any(grepl("phs_page", output)))
  expect_true(any(grepl("Summary", output)))
  expect_true(any(grepl("2 children", output)))
})

test_that("print.phs_content handles no children", {
  kpi <- phs_kpi(title = "Cases", value = 100)
  output <- capture.output(print(kpi))
  # The canonical type prints, not the internal subclass.
  expect_true(any(grepl("<phs_kpi>", output, fixed = TRUE)))
  expect_false(any(grepl("phs_kpi_static", output, fixed = TRUE)))
  expect_true(any(grepl("Cases", output)))
  expect_false(any(grepl("children", output)))
})

test_that("print.phs_content shows the canonical type for both KPI shapes", {
  static <- phs_kpi(title = "A", value = 1)
  driven <- phs_kpi(data.frame(n = 1:3), column = "n", calc = "sum", title = "B")
  expect_true(any(grepl("<phs_kpi>", capture.output(print(static)), fixed = TRUE)))
  expect_true(any(grepl("<phs_kpi>", capture.output(print(driven)), fixed = TRUE)))
})


# ==============================================================================
# Composition (nesting)
# ==============================================================================

test_that("full page hierarchy can be constructed", {
  page <- phs_page("Summary",
    phs_section("KPIs",
      layout = "columns",
      phs_kpi(title = "A", value = 100, trend = "+5%"),
      phs_kpi(title = "B", value = 200, trend = "-3%", trend_val = "negative")
    ),
    phs_section(
      "Data",
      phs_table(mtcars, caption = "Cars"),
      phs_chart(data.frame(x = 1:10), function(data) plot(data),
        title = "Chart",
        alt_text = "Test chart"
      ),
      phs_text("Some analysis text here.")
    ),
    icon = "house"
  )

  expect_s3_class(page, "phs_page")
  expect_length(page$children, 2)
  expect_s3_class(page$children[[1]], "phs_section")
  expect_length(page$children[[1]]$children, 2)
  expect_s3_class(page$children[[1]]$children[[1]], "phs_kpi")
  expect_s3_class(page$children[[2]], "phs_section")
  expect_length(page$children[[2]]$children, 3)
  expect_s3_class(page$children[[2]]$children[[1]], "phs_table")
  expect_s3_class(page$children[[2]]$children[[2]], "phs_chart")
  expect_s3_class(page$children[[2]]$children[[3]], "phs_text")
})

test_that("phs_page accepts leaf content directly (without section)", {
  page <- phs_page(
    "Simple",
    phs_text("Just a text block"),
    phs_kpi(title = "Metric", value = 42)
  )
  expect_length(page$children, 2)
  expect_s3_class(page$children[[1]], "phs_text")
  expect_s3_class(page$children[[2]], "phs_kpi")
})

test_that("phs_section accepts phs_custom", {
  section <- phs_section(
    "Advanced",
    phs_custom(ui = htmltools::tags$div("Custom content"))
  )
  expect_length(section$children, 1)
  expect_s3_class(section$children[[1]], "phs_custom")
})
