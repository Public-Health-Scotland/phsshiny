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
                 engine = "d3"),
    "engine"
  )
})

test_that("write_chart_png writes a PNG from a static chart", {
  file <- tempfile(fileext = ".png")
  on.exit(unlink(file), add = TRUE)
  write_chart_png(
    file        = file,
    render_func = function(data) plot(data$x, data$y),
    data_fn     = function() data.frame(x = 1:5, y = (1:5)^2),
    engine      = "plot"
  )
  expect_true(file.exists(file))
  expect_gt(file.info(file)$size, 0)
})

test_that("write_chart_png writes a no-data placeholder for an empty frame", {
  file <- tempfile(fileext = ".png")
  on.exit(unlink(file), add = TRUE)
  write_chart_png(
    file        = file,
    render_func = function(data) plot(data$x),
    data_fn     = function() data.frame(x = numeric(0)),
    engine      = "plot"
  )
  expect_true(file.exists(file))
  expect_gt(file.info(file)$size, 0)
})
