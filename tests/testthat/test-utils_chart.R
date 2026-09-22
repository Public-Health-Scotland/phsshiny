# Tests for the chart-engine seam (R/utils_chart.R). Every chart renders
# through these helpers, so a new engine is added here once.

test_that("build_chart_output returns the placeholder for the plot engine", {
  out <- build_chart_output("cid", engine = "plot", height = "400px")
  html <- as.character(out)
  expect_true(grepl("cid", html))
  expect_true(grepl("shiny-plot-output|plot-container|id=\"cid\"", html))
})

test_that("build_chart_output uses plotly for the plotly engine", {
  skip_if_not_installed("plotly")
  out <- build_chart_output("cid", engine = "plotly", height = "400px")
  html <- as.character(out)
  expect_true(grepl("cid", html))
  expect_true(grepl("plotly|html-widget", html))
})

test_that("build_chart_output rejects an unknown engine", {
  expect_error(build_chart_output("cid", engine = "d3"), "engine")
})

test_that("render_chart assigns a render function to the output id", {
  # An environment gives the reference semantics a shinyoutput has, without a
  # running session, matching the table-seam test.
  output <- new.env()
  render_chart(
    output      = output,
    id          = "cid",
    data_fn     = function() data.frame(x = 1:3, y = 1:3),
    render_func = function(data) plot(data$x, data$y),
    engine      = "plot",
    alt_text    = "test"
  )
  expect_true(is.function(output[["cid"]]))
})

test_that("render_chart rejects an unknown engine", {
  expect_error(
    render_chart(new.env(), "cid",
      data_fn = function() data.frame(x = 1),
      render_func = function(data) NULL,
      engine = "d3"
    ),
    "engine"
  )
})

test_that("export_file_stem makes a file-safe name from the chart title", {
  expect_identical(export_file_stem("Cases by board (2025)"), "Cases_by_board__2025_")
  expect_identical(export_file_stem(NULL), "chart")
  expect_identical(export_file_stem(NULL, fallback = "chart_data"), "chart_data")
})

