# Whatever leaves the app carries where it came from and how it was filtered,
# so a pasted chart or a forwarded spreadsheet is never unattributed.

desc_map <- list(
  year = list(id = "year", label = "Year"),
  board = list(id = "board", label = "Health board")
)
outcomes <- list(
  list(id = "year", spec = list(operator = "%in%", value = 2025), outcome = "applied"),
  list(id = "board", spec = NULL, outcome = "skipped", reason = "column not in this data")
)

test_that("filter lines state applied values and disclose the rest", {
  lines <- export_filter_lines(outcomes, desc_map)
  expect_identical(lines[[1]], "Year: 2025")
  expect_match(lines[[2]], "Health board not applied")
  expect_identical(export_filter_lines(list(), desc_map), character(0))
})

test_that("export_about gathers title, metadata, filters and licence", {
  about <- export_about(
    title = "Admissions", subtitle = "By year",
    metadata = list(source = "SMR01", data_period = "2019 to 2025", notes = "Provisional"),
    filter_lines = "Year: 2025", rows = "shown",
    exported = as.Date("2026-09-22")
  )
  expect_identical(about$title, "Admissions")
  expect_identical(about$source, "SMR01")
  expect_identical(about$data_period, "2019 to 2025")
  expect_identical(about$filters, "Year: 2025")
  expect_identical(about$rows, "Rows as shown")
  expect_identical(about$exported, "22 September 2026")
  expect_match(about$licence, "Open Government Licence")
})

test_that("the about frame lists one filter per row", {
  about <- export_about(
    title = "Admissions", subtitle = NULL, metadata = NULL,
    filter_lines = c("Year: 2025", "Sex: Female"), rows = "all",
    exported = as.Date("2026-09-22")
  )
  frame <- export_about_frame(about)
  expect_identical(names(frame), c("Item", "Detail"))
  expect_identical(frame$Detail[frame$Item == "Filter"], c("Year: 2025", "Sex: Female"))
  expect_identical(frame$Detail[frame$Item == "Rows"], "All rows")
  expect_false("Subtitle" %in% frame$Item)
})

test_that("no filters is stated rather than left blank", {
  about <- export_about("A", NULL, NULL, character(0), exported = as.Date("2026-09-22"))
  frame <- export_about_frame(about)
  expect_identical(frame$Detail[frame$Item == "Filter"], "None")
})

test_that("the footer text joins source, filters and export date", {
  about <- export_about("A", NULL, list(source = "SMR01"), "Year: 2025",
    exported = as.Date("2026-09-22")
  )
  text <- export_footer_text(about)
  expect_match(text, "Source: SMR01", fixed = TRUE)
  expect_match(text, "Filtered by Year: 2025", fixed = TRUE)
  expect_match(text, "Exported 22 September 2026", fixed = TRUE)
})
