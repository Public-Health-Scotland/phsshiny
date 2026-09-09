# Values arriving from the browser are validated against the descriptor
# that declared the input before any filter is built from them. A value
# the descriptor could not have produced becomes no selection.

fake_input <- function(...) list(...)

test_that("select keeps only declared choices", {
  f <- phs_filter_select("hb", "hb", "Board",
    choices = c("A", "B", "C"),
    multiple = TRUE
  )
  expect_equal(validate_filter_input(f, c("A", "Z", "C")), c("A", "C"))
})

test_that("single select with an undeclared value becomes no selection", {
  f <- phs_filter_select("hb", "hb", "Board", choices = c("A", "B"))
  expect_null(validate_filter_input(f, "Z"))
  expect_equal(validate_filter_input(f, "B"), "B")
})

test_that("tree select validates against leaves", {
  # phs_filter_select_tree() requires a genuinely nested shape (a list of
  # lists) - a named list of plain vectors is the flat/grouped shape that
  # phs_filter_select() handles, and the constructor rejects it.
  f <- phs_filter_select_tree("area", "area", "Area",
    choices = list(
      North = list("N1", "N2"),
      South = list("S1")
    ),
    multiple = TRUE
  )
  expect_equal(validate_filter_input(f, c("N1", "North", "S1")), c("N1", "S1"))
})

test_that("range clamps to declared bounds and keeps a cleared side", {
  f <- phs_filter_range("yr", "yr", "Year", min = 2000, max = 2020)
  expect_equal(validate_filter_input(f, c(1990, 2030)), c(2000, 2020))
  expect_equal(validate_filter_input(f, c(2005, NA)), c(2005, NA))
})

test_that("range with non-numeric content becomes no selection", {
  f <- phs_filter_range("yr", "yr", "Year", min = 2000, max = 2020)
  expect_null(validate_filter_input(f, c("a", "b")))
  expect_null(validate_filter_input(f, 2005))
})

test_that("date range clamps and rejects unparseable dates", {
  f <- phs_filter_range_date("d", "d", "Date",
    start = as.Date("2020-01-01"),
    end = as.Date("2020-12-31")
  )
  out <- validate_filter_input(f, as.Date(c("2019-06-01", "2021-06-01")))
  expect_equal(out, as.Date(c("2020-01-01", "2020-12-31")))
  expect_null(validate_filter_input(f, c("not", "dates")))
})

test_that("date range keeps a cleared side", {
  f <- phs_filter_range_date("d", "d", "Date",
    start = as.Date("2020-01-01"),
    end = as.Date("2020-12-31")
  )
  out <- validate_filter_input(f, as.Date(c("2020-06-01", NA)))
  expect_equal(out, as.Date(c("2020-06-01", NA)))
})

test_that("scoped level outside the declared levels falls back", {
  lookup <- data.frame(
    area_type = c("Health Board", "Health Board", "Council"),
    area_name = c("A", "B", "C")
  )
  f <- phs_filter_select_scoped(
    label = "Area", data = lookup,
    levels = phs_scoped_lookup(
      level_column = "area_type",
      value_column = "area_name"
    )
  )
  out <- validate_filter_input(f, list(level = "Nope", value = "A"))
  expect_equal(out$level, f$selected_level)
  out2 <- validate_filter_input(f, list(level = "Council", value = c("C", "ZZ")))
  expect_equal(out2$value, "C")
})

test_that("custom filters pass their value through", {
  f <- phs_filter_custom("c", "Custom",
    ui = function(id) NULL,
    filter_func = function(df, val) df
  )
  expect_equal(validate_filter_input(f, list(any = "thing")), list(any = "thing"))
})

test_that("read_filter_input applies the validation", {
  f <- phs_filter_select("hb", "hb", "Board",
    choices = c("A", "B"),
    multiple = TRUE
  )
  expect_equal(read_filter_input(fake_input(hb = c("B", "Z")), f), "B")
})

test_that("a rejected value is reported in dev mode", {
  informed <- FALSE
  testthat::local_mocked_bindings(dev_inform = function(...) informed <<- TRUE)
  f <- phs_filter_select("hb", "hb", "Board", choices = c("A", "B"))
  validate_filter_input(f, "Z")
  expect_true(informed)
})

test_that("a single-select given more than one declared value is reported and rejected", {
  informed <- FALSE
  testthat::local_mocked_bindings(dev_inform = function(...) informed <<- TRUE)
  f <- phs_filter_select("hb", "hb", "Board", choices = c("A", "B"))
  expect_null(validate_filter_input(f, c("A", "B")))
  expect_true(informed)
})

test_that("switch value outside its choices resolves to the default", {
  s <- phs_switch("view", "View", choices = c("Chart", "Table"))
  expect_equal(resolve_switch_value(s, "Chart"), "Chart")
  expect_equal(resolve_switch_value(s, "Nope"), s$selected)
  expect_equal(resolve_switch_value(s, NULL), s$selected)
})

test_that("a filter class with no validation method is reported and rejected", {
  informed <- FALSE
  testthat::local_mocked_bindings(dev_inform = function(...) informed <<- TRUE)
  f <- structure(list(id = "z"), class = c("phs_filter_mystery", "phs_filter"))
  expect_null(validate_filter_input(f, "anything"))
  expect_true(informed)
})

test_that("a single select given an empty string is quietly no selection", {
  informed <- FALSE
  testthat::local_mocked_bindings(dev_inform = function(...) informed <<- TRUE)
  f <- phs_filter_select("hb", "hb", "Board", choices = c("A", "B"))
  expect_null(validate_filter_input(f, ""))
  expect_false(informed)
})
