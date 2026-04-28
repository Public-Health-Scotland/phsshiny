# Tests for internal state-machine helpers in materialise_filters.R.
# These helpers are the single source of truth for:
#   - when a filter value is "at default" (no filter applied)
#   - what a filter spec looks like when value is non-default
#   - what the descriptor's declared default input value is
# They are not exported; we access them via ::: to pin behaviour.

filter_is_at_default <- phsshiny:::filter_is_at_default
build_filter_spec    <- phsshiny:::build_filter_spec
get_default_input    <- phsshiny:::get_default_input_value


# ==============================================================================
# filter_is_at_default
# ==============================================================================

test_that("filter_is_at_default: NULL and zero-length values are always default", {
  f <- phs_filter_select("x", "X", "X", c("A", "B"), all_option = NULL)
  expect_true(filter_is_at_default(f, NULL))
  expect_true(filter_is_at_default(f, character(0)))
})

test_that("filter_is_at_default: select with all_option treats sentinel as default", {
  f <- phs_filter_select("x", "X", "X", c("A", "B"),
                          multiple = TRUE, all_option = "All")
  sentinel <- phsshiny:::PHS_FILTER_ALL_SENTINEL
  expect_true(filter_is_at_default(f, sentinel))
  expect_true(filter_is_at_default(f, c(sentinel, "A")))  # sentinel present anywhere
  expect_false(filter_is_at_default(f, "A"))
})

test_that("filter_is_at_default: select without all_option compares to selected", {
  f <- phs_filter_select("x", "X", "X", c("A", "B"),
                          selected = "A", all_option = NULL)
  expect_true(filter_is_at_default(f, "A"))
  expect_false(filter_is_at_default(f, "B"))
})

test_that("filter_is_at_default: range is at default when value spans or exceeds bounds", {
  f <- phs_filter_range("y", "Y", "Y", min = 2020, max = 2024)
  expect_true(filter_is_at_default(f, c(2020, 2024)))
  expect_true(filter_is_at_default(f, c(2019, 2025)))  # outside bounds still default
  expect_false(filter_is_at_default(f, c(2021, 2024)))
  expect_false(filter_is_at_default(f, c(2020, 2023)))
})

test_that("filter_is_at_default: date_range is at default when span covers full range", {
  f <- phs_filter_date_range("d", "D", "D",
                              start = as.Date("2020-01-01"),
                              end   = as.Date("2024-12-31"))
  expect_true(filter_is_at_default(f, c(as.Date("2020-01-01"), as.Date("2024-12-31"))))
  expect_true(filter_is_at_default(f, c(as.Date("2019-01-01"), as.Date("2025-01-01"))))
  expect_false(filter_is_at_default(f, c(as.Date("2021-01-01"), as.Date("2024-12-31"))))
})

test_that("filter_is_at_default: custom compares to default_value (and FALSE)", {
  f <- phs_filter_custom("c", "C", "C", ui = function(ns) NULL,
                          filter_func = function(d, v) d, default_value = 0)
  expect_true(filter_is_at_default(f, 0))
  expect_true(filter_is_at_default(f, FALSE))  # explicit FALSE is also default
  expect_false(filter_is_at_default(f, 5))
})


# ==============================================================================
# build_filter_spec
# ==============================================================================

test_that("build_filter_spec returns NULL when value is at default", {
  f <- phs_filter_select("x", "X", "X", c("A", "B"), all_option = NULL)
  expect_null(build_filter_spec(f, NULL))
  expect_null(build_filter_spec(f, character(0)))
})

test_that("build_filter_spec emits %in% for multi-select, == for single-select", {
  f_multi  <- phs_filter_select("x", "X", "X", c("A", "B"),
                                 multiple = TRUE,  all_option = NULL)
  f_single <- phs_filter_select("x", "X", "X", c("A", "B"),
                                 multiple = FALSE, all_option = NULL)
  expect_equal(build_filter_spec(f_multi,  "B")$operator, "%in%")
  expect_equal(build_filter_spec(f_single, "B")$operator, "==")
})

test_that("build_filter_spec produces 'between' operator for range filters", {
  f    <- phs_filter_range("y", "Y", "Y", min = 2020, max = 2024)
  spec <- build_filter_spec(f, c(2021, 2023))
  expect_equal(spec$operator, "between")
  expect_equal(spec$value,    c(2021, 2023))
  expect_equal(spec$column,   "Y")
})

test_that("build_filter_spec produces 'date_between' operator for date_range filters", {
  f    <- phs_filter_date_range("d", "D", "D",
                                 start = as.Date("2020-01-01"),
                                 end   = as.Date("2024-12-31"))
  spec <- build_filter_spec(f, c(as.Date("2021-06-01"), as.Date("2022-06-01")))
  expect_equal(spec$operator, "date_between")
  expect_equal(spec$value,    c(as.Date("2021-06-01"), as.Date("2022-06-01")))
})

test_that("build_filter_spec returns NULL when date_range value has wrong arity", {
  f <- phs_filter_date_range("d", "D", "D",
                              start = as.Date("2020-01-01"),
                              end   = as.Date("2024-12-31"))
  expect_null(build_filter_spec(f, as.Date("2021-06-01")))          # 1 date
  expect_null(build_filter_spec(f, c(as.Date("2021-01-01"),
                                     as.Date("2021-06-01"),
                                     as.Date("2021-12-01"))))       # 3 dates
})

test_that("build_filter_spec carries the filter_func through custom specs", {
  my_fn <- function(d, v) d[d$Value >= v, ]
  f     <- phs_filter_custom("c", "Value", "Value",
                              ui = function(ns) NULL,
                              filter_func = my_fn, default_value = 0)
  spec  <- build_filter_spec(f, 5)
  expect_equal(spec$operator,    "custom")
  expect_equal(spec$value,       5)
  expect_identical(spec$filter_func, my_fn)
})


# ==============================================================================
# get_default_input_value
# ==============================================================================

test_that("get_default_input_value reads declared defaults per filter type", {
  expect_equal(
    get_default_input(phs_filter_select("x", "X", "X", c("A", "B"),
                                         selected = "B", all_option = NULL)),
    "B"
  )
  expect_equal(
    get_default_input(phs_filter_range("y", "Y", "Y",
                                        min = 2020, max = 2024,
                                        value = c(2021, 2023))),
    c(2021, 2023)
  )
  expect_equal(
    get_default_input(phs_filter_date_range("d", "D", "D",
                                             start = as.Date("2020-01-01"),
                                             end   = as.Date("2024-12-31"))),
    c(as.Date("2020-01-01"), as.Date("2024-12-31"))
  )
  expect_equal(
    get_default_input(phs_filter_custom("c", "C", "C",
                                         ui = function(ns) NULL,
                                         filter_func = function(d, v) d,
                                         default_value = 42)),
    42
  )
})

test_that("get_default_input_value falls back to FALSE for custom without default", {
  f <- phs_filter_custom("c", "C", "C",
                          ui = function(ns) NULL,
                          filter_func = function(d, v) d,
                          default_value = NULL)
  expect_false(get_default_input(f))
})


# ==============================================================================
# Round-trip: build_filter_spec → spec_to_input_value → build_filter_spec
# ==============================================================================
# spec_to_input_value is the inverse of build_filter_spec.
# After an Apply → Reset cycle we rely on this round-trip returning to default.

test_that("round-trip build → spec_to_input → build is stable for select", {
  f     <- phs_filter_select("x", "X", "X", c("A", "B", "C"),
                              multiple = TRUE, all_option = NULL)
  spec1 <- build_filter_spec(f, c("A", "B"))
  val   <- phsshiny:::spec_to_input_value(spec1, f)
  spec2 <- build_filter_spec(f, val)
  expect_equal(spec1, spec2)
})

test_that("round-trip build → spec_to_input → build is stable for range", {
  f     <- phs_filter_range("y", "Y", "Y", min = 0, max = 100)
  spec1 <- build_filter_spec(f, c(10, 90))
  val   <- phsshiny:::spec_to_input_value(spec1, f)
  spec2 <- build_filter_spec(f, val)
  expect_equal(spec1, spec2)
})
