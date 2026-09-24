# Download settings arrive from the browser and are not trusted. Every field
# is checked against what the component allows before a file is written.

chart_target <- list(
  kind = "chart", engine = "plot", allow_all_rows = FALSE, svg_available = TRUE
)
table_target <- list(
  kind = "table", engine = NULL, allow_all_rows = TRUE, svg_available = TRUE
)

test_that("a valid image request is returned cleaned", {
  out <- check_export_settings(
    list(
      what = "image", format = "png", width = 1600, height = 900,
      annotate = TRUE, filename = "Admissions by year_20260922"
    ),
    chart_target
  )
  expect_identical(out$what, "image")
  expect_identical(out$format, "png")
  expect_identical(out$width, 1600L)
  expect_identical(out$height, 900L)
  expect_true(out$annotate)
  expect_identical(out$filename, "Admissions_by_year_20260922.png")
})

test_that("a valid data request is returned cleaned", {
  out <- check_export_settings(
    list(what = "data", format = "xlsx", rows = "all", filename = "cases"),
    table_target
  )
  expect_identical(out$format, "xlsx")
  expect_identical(out$rows, "all")
  expect_identical(out$filename, "cases.xlsx")
})

test_that("unknown or mismatched formats are refused", {
  expect_error(
    check_export_settings(
      list(what = "image", format = "gif", width = 800, height = 600), chart_target
    ),
    class = "phs_export_refused"
  )
  expect_error(
    check_export_settings(list(what = "data", format = "png"), table_target),
    class = "phs_export_refused"
  )
  expect_error(
    check_export_settings(
      list(what = "image", format = "png", width = 800, height = 600), table_target
    ),
    class = "phs_export_refused"
  )
})

test_that("SVG is refused where the server cannot draw it", {
  no_svg <- utils::modifyList(chart_target, list(svg_available = FALSE))
  expect_error(
    check_export_settings(list(what = "image", format = "svg", width = 800, height = 600), no_svg),
    class = "phs_export_refused"
  )
})

test_that("sizes outside 300 to 4000 pixels are refused", {
  for (size in list(c(299, 600), c(800, 4001), c(NA, 600), c("big", 600), c(800.5, 600))) {
    expect_error(
      check_export_settings(
        list(what = "image", format = "png", width = size[[1]], height = size[[2]]),
        chart_target
      ),
      class = "phs_export_refused"
    )
  }
})

test_that("all rows are refused unless the component allows them", {
  expect_error(
    check_export_settings(list(what = "data", format = "csv", rows = "all"), chart_target),
    class = "phs_export_refused"
  )
  out <- check_export_settings(list(what = "data", format = "csv"), chart_target)
  expect_identical(out$rows, "shown")
})

test_that("file names lose path characters and fall back when empty", {
  out <- check_export_settings(
    list(what = "data", format = "csv", filename = "../../etc/passwd"),
    table_target
  )
  expect_identical(out$filename, "______etc_passwd.csv")

  out <- check_export_settings(list(what = "data", format = "csv", filename = ""), table_target)
  expect_identical(out$filename, "download.csv")

  long <- strrep("a", 300)
  out <- check_export_settings(list(what = "data", format = "csv", filename = long), table_target)
  expect_identical(nchar(out$filename), 104L)
})

test_that("annotate defaults to TRUE and must be logical", {
  out <- check_export_settings(
    list(what = "image", format = "png", width = 800, height = 600),
    chart_target
  )
  expect_true(out$annotate)
  expect_error(
    check_export_settings(
      list(what = "image", format = "png", width = 800, height = 600, annotate = "no"),
      chart_target
    ),
    class = "phs_export_refused"
  )
})

test_that("a settings value that is not a list is refused", {
  expect_error(check_export_settings("png", chart_target), class = "phs_export_refused")
})
