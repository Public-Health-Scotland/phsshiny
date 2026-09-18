# A component whose data has not been read yet reserves its space and
# says what is coming. The column names come from the contract where
# there is one, from the data where it is already in memory, and from
# nowhere otherwise, which is the same order the rest of the package
# takes a dataset's shape in.

skeleton_contract <- function() {
  phs_data_contract(
    name = "Admissions",
    columns = list(
      Year = phs_data_column("gYear"),
      Board = phs_data_column("string"),
      Admissions = phs_data_column("integer")
    ),
    grain = c("Year", "Board"),
    lowest_geography = "S08",
    disclosure_control = phs_disclosure_control("not_required")
  )
}

test_that("declared_columns takes its names from a contract first", {
  d <- phs_data(
    "Admissions",
    function() data.frame(Something = 1L),
    contract = skeleton_contract()
  )
  expect_equal(declared_columns(d), c("Year", "Board", "Admissions"))
})

test_that("declared_columns falls back to a resident frame", {
  frame <- data.frame(Year = 2024L, Board = "NHS Lothian")
  expect_equal(declared_columns(phs_data("A", frame)), c("Year", "Board"))
  expect_equal(declared_columns(frame), c("Year", "Board"))
})

test_that("declared_columns knows nothing about a deferred origin with no contract", {
  expect_null(declared_columns(phs_data("A", function() data.frame(x = 1))))
  expect_null(declared_columns(function() data.frame(x = 1)))
})

test_that("a table placeholder names the contract's columns", {
  html <- as.character(build_table_skeleton("t1", c("Year", "Board")))
  expect_true(grepl("Year", html, fixed = TRUE))
  expect_true(grepl("Board", html, fixed = TRUE))
  expect_true(grepl('data-phs-skeleton-for="t1"', html, fixed = TRUE))
})

test_that("a placeholder is hidden from a screen reader", {
  # The card is marked busy, which is what a screen reader should hear.
  # Placeholder rows are not data and must not be read out as if they
  # were.
  for (html in list(
    as.character(build_table_skeleton("t1", c("Year"))),
    as.character(build_chart_skeleton("c1")),
    as.character(build_kpi_skeleton("k1"))
  )) {
    expect_true(grepl('aria-hidden="true"', html, fixed = TRUE))
  }
})

test_that("a table with a contract renders a placeholder naming its columns", {
  d <- phs_data(
    "Admissions",
    function() data.frame(Year = 2024L, Board = "x", Admissions = 1L),
    contract = skeleton_contract()
  )
  ui <- as.character(materialise(phs_table(d))$ui)
  expect_true(grepl("phs-skeleton", ui, fixed = TRUE))
  expect_true(grepl("Board", ui, fixed = TRUE))
})

test_that("a table's placeholder holds as many rows as the table will show", {
  # page_length is the table's own answer to "how many rows will this
  # show", known when the interface is built, so the placeholder should
  # match it rather than a number picked without reference to the table.
  d <- phs_data(
    "Admissions",
    function() data.frame(Year = 2024L, Board = "x", Admissions = 1L),
    contract = skeleton_contract()
  )
  ui <- as.character(materialise(phs_table(d, page_length = 3L))$ui)
  expect_equal(lengths(regmatches(ui, gregexpr("phs-skeleton-row", ui))), 3L)
})

test_that("a chart and a KPI reserve their space too", {
  frame <- data.frame(Year = 2024L, Admissions = 1L)
  chart_ui <- as.character(materialise(phs_chart(
    frame,
    render_func = function(data) NULL,
    alt_text = "A chart"
  ))$ui)
  expect_true(grepl("phs-skeleton", chart_ui, fixed = TRUE))
  kpi_ui <- as.character(materialise(phs_kpi(
    frame,
    column = "Admissions", calc = "sum", title = "Admissions"
  ))$ui)
  expect_true(grepl("phs-skeleton", kpi_ui, fixed = TRUE))
})

test_that("a chart with no data tab reserves its space too", {
  # phs_chart() has two body shapes: a tabbed pane (the default, covered
  # above) and this plain wrapper when the data tab is switched off. Each
  # shape has its own place to insert the placeholder, so each needs its
  # own coverage.
  frame <- data.frame(Year = 2024L, Admissions = 1L)
  chart_ui <- as.character(materialise(phs_chart(
    frame,
    render_func = function(data) NULL,
    alt_text = "A chart",
    show_data_tab = FALSE
  ))$ui)
  expect_true(grepl("phs-skeleton", chart_ui, fixed = TRUE))
})

test_that("a static KPI has nothing to wait for", {
  ui <- as.character(materialise(phs_kpi(title = "Boards", value = 14))$ui)
  expect_false(grepl("phs-skeleton", ui, fixed = TRUE))
})
