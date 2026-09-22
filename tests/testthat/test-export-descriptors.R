test_that("tables and charts default to downloading rows as shown only", {
  tbl <- phs_table(data.frame(x = 1))
  expect_false(tbl$download_all_rows)

  chart <- phs_chart(data.frame(x = 1), function(d) plot(d$x), alt_text = "A")
  expect_false(chart$download_all_rows)
})

test_that("download_all_rows is stored when allowed", {
  tbl <- phs_table(data.frame(x = 1), download_all_rows = TRUE)
  expect_true(tbl$download_all_rows)

  chart <- phs_chart(data.frame(x = 1), function(d) plot(d$x),
    alt_text = "A", download_all_rows = TRUE
  )
  expect_true(chart$download_all_rows)
})

test_that("download_all_rows needs downloads switched on", {
  expect_error(
    phs_table(data.frame(x = 1), download = FALSE, download_all_rows = TRUE),
    "download = TRUE"
  )
  expect_error(
    phs_chart(data.frame(x = 1), function(d) plot(d$x),
      alt_text = "A", download = FALSE, download_all_rows = TRUE
    ),
    "download = TRUE"
  )
})

test_that("download_all_rows must be a single logical", {
  expect_error(phs_table(data.frame(x = 1), download_all_rows = "yes"))
})
