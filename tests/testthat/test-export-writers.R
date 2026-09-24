# Each format produces a file a reader can open, with attribution drawn into
# images and written into a second sheet for Excel.

about <- export_about(
  "Admissions", "By year", list(source = "SMR01"), "Year: 2025",
  exported = as.Date("2026-09-22")
)
df <- data.frame(year = 2019:2025, n = c(5, 6, 7, 8, 9, 10, 11))

test_that("a base R chart writes PNG and SVG at the requested size", {
  png_file <- withr::local_tempfile(fileext = ".png")
  write_chart_image(png_file, function(d) plot(d$year, d$n), df, "png", 800, 500, about)
  expect_gt(file.size(png_file), 0)
  dims <- dim(png::readPNG(png_file))
  expect_identical(dims[1:2], c(500L, 800L))

  skip_if_not(export_svg_available())
  svg_file <- withr::local_tempfile(fileext = ".svg")
  write_chart_image(svg_file, function(d) plot(d$year, d$n), df, "svg", 800, 500, about)
  svg <- paste(readLines(svg_file, warn = FALSE), collapse = "\n")
  expect_match(svg, "<svg", fixed = TRUE)
})

test_that("the SVG probe declines without opening a device when Cairo is not declared", {
  # Tests probe_svg_device() directly rather than export_svg_available(),
  # which caches its result for the life of the process. A test that reads
  # the cache cannot force this branch once another test has already
  # populated it, and this way leaves no shared state changed afterwards.
  local_mocked_bindings(capabilities = function(...) FALSE, .package = "base")
  expect_false(probe_svg_device())
})

test_that("annotate_ggplot adds the title, subtitle and source through labs()", {
  skip_if_not_installed("ggplot2")
  p <- ggplot2::ggplot(df, ggplot2::aes(year, n)) + ggplot2::geom_line()
  footer_lines <- strwrap(export_footer_text(about), width = 100)
  annotated <- annotate_ggplot(p, about, footer_lines)
  expect_identical(annotated$labels$title, "Admissions")
  expect_identical(annotated$labels$subtitle, "By year")
  expect_match(annotated$labels$caption, "Source: SMR01", fixed = TRUE)
})

test_that("write_chart_image writes a non-empty PNG for a ggplot chart", {
  skip_if_not_installed("ggplot2")
  file <- withr::local_tempfile(fileext = ".png")
  write_chart_image(
    file,
    function(d) ggplot2::ggplot(d, ggplot2::aes(year, n)) + ggplot2::geom_line(),
    df, "png", 800, 500, about
  )
  expect_gt(file.size(file), 0)
})

test_that("an image without attribution leaves the plot alone", {
  file <- withr::local_tempfile(fileext = ".png")
  expect_no_error(
    write_chart_image(file, function(d) plot(d$year, d$n), df, "png", 800, 500, NULL)
  )
  expect_gt(file.size(file), 0)
})

test_that("an empty frame writes a no-data image", {
  file <- withr::local_tempfile(fileext = ".png")
  write_chart_image(file, function(d) plot(d$year, d$n), df[0, ], "png", 800, 500, about)
  expect_gt(file.size(file), 0)
})

test_that("a drawing error is raised for the dialog to report", {
  file <- withr::local_tempfile(fileext = ".png")
  expect_error(
    write_chart_image(file, function(d) stop("boom"), df, "png", 800, 500, about),
    class = "phs_export_draw_failed"
  )
})

test_that("CSV holds the data only", {
  file <- withr::local_tempfile(fileext = ".csv")
  write_data_file(file, df, "csv", about)
  # expect_equal is used rather than expect_identical. CSV has no
  # integer/double distinction, so a whole-number column comes back as
  # integer even though it went in as double. The values, not the storage
  # type, are what CSV promises to hold.
  expect_equal(utils::read.csv(file), df)
})

test_that("Excel holds the data and an About this data sheet", {
  skip_if_not_installed("readxl")
  file <- withr::local_tempfile(fileext = ".xlsx")
  write_data_file(file, df, "xlsx", about)
  expect_identical(readxl::excel_sheets(file), c("Data", "About this data"))
  about_sheet <- readxl::read_excel(file, sheet = "About this data")
  expect_true("SMR01" %in% about_sheet$Detail)
  expect_true("Year: 2025" %in% about_sheet$Detail)
})
