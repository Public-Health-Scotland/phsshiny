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

test_that("write_chart_png writes a PNG from a static chart", {
  file <- tempfile(fileext = ".png")
  on.exit(unlink(file), add = TRUE)
  write_chart_png(
    file        = file,
    render_func = function(data) plot(data$x, data$y),
    data_fn     = function() data.frame(x = 1:5, y = (1:5)^2)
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
    data_fn     = function() data.frame(x = numeric(0))
  )
  expect_true(file.exists(file))
  expect_gt(file.info(file)$size, 0)
})

test_that("write_chart_png draws static charts only", {
  # Plotly charts export in the browser, so the server writer has no engine
  # argument to pass a plotly chart through.
  expect_false("engine" %in% names(formals(write_chart_png)))
})

test_that("export_file_stem makes a file-safe name from the chart title", {
  expect_identical(export_file_stem("Cases by board (2025)"), "Cases_by_board__2025_")
  expect_identical(export_file_stem(NULL), "chart")
  expect_identical(export_file_stem(NULL, fallback = "chart_data"), "chart_data")
})

test_that("build_chart_export_control uses a server download for the plot engine", {
  html <- as.character(build_chart_export_control(
    "cid_download",
    engine = "plot", chart_output_id = "cid", file_stem = "My_chart"
  ))
  expect_match(html, "shiny-download-link", fixed = TRUE)
  expect_match(html, "id=\"cid_download\"")
  expect_no_match(html, "data-phs-plotly-export", fixed = TRUE)
})

test_that("build_chart_export_control exports plotly charts in the browser", {
  control <- build_chart_export_control(
    "cid_download",
    engine = "plotly", chart_output_id = "cid", file_stem = "My_chart"
  )
  html <- as.character(control)
  expect_match(html, "<button", fixed = TRUE)
  expect_match(html, "type=\"button\"")
  expect_match(html, "data-phs-plotly-export=\"cid\"")
  expect_match(html, "data-phs-export-filename=\"My_chart\"")
  expect_no_match(html, "shiny-download-link", fixed = TRUE)

  deps <- htmltools::findDependencies(control)
  expect_true("phs-chart-export" %in% vapply(deps, `[[`, "", "name"))
})

test_that("build_chart_export_control rejects an unknown engine", {
  expect_error(
    build_chart_export_control("id", engine = "d3", chart_output_id = "c", file_stem = "s"),
    "engine"
  )
})

test_that("a plotly chart card exports in the browser and a static one from the server", {
  skip_if_not_installed("plotly")
  plotly_card <- materialise(phs_chart(
    title = "Cases", data = data.frame(x = 1:3, y = 1:3),
    render_func = function(d) plotly::plot_ly(d, x = ~x, y = ~y),
    engine = "plotly", download = TRUE, alt_text = "Cases rising"
  ))
  plotly_html <- as.character(htmltools::renderTags(plotly_card$ui)$html)
  expect_match(plotly_html, "data-phs-plotly-export", fixed = TRUE)
  expect_match(plotly_html, "data-phs-export-filename=\"Cases\"", fixed = TRUE)

  static_card <- materialise(phs_chart(
    title = "Cases", data = data.frame(x = 1:3, y = 1:3),
    render_func = function(d) plot(d$x, d$y),
    engine = "plot", download = TRUE, alt_text = "Cases rising"
  ))
  static_html <- as.character(htmltools::renderTags(static_card$ui)$html)
  expect_match(static_html, "shiny-download-link", fixed = TRUE)
  expect_no_match(static_html, "data-phs-plotly-export", fixed = TRUE)
})
