# Checking compares a dataset with its contract. A pipeline author runs this
# before publishing. The same comparison runs when an application reads the
# data, so a change in shape is caught at the boundary rather than absorbed
# into whatever reads it next.

check_contract <- function() {
  phs_data_contract(
    name    = "Admissions",
    columns = list(
      year    = phs_data_column("integer", required = TRUE),
      hb_name = phs_data_column("string",  required = TRUE),
      n       = phs_data_column("integer")
    ),
    grain              = c("year", "hb_name"),
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control("not_required")
  )
}

good_data <- function() {
  data.frame(year = c(2023L, 2024L), hb_name = c("A", "B"), n = c(1L, 2L))
}

test_that("data matching its contract reports nothing", {
  expect_length(check_data_contract(good_data(), check_contract()), 0)
})

test_that("a missing column is reported", {
  df <- good_data()
  df$hb_name <- NULL

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "missing_column")
  expect_equal(found[[1]]$column, "hb_name")
})

test_that("a renamed column is reported as both missing and unexpected", {
  df <- good_data()
  names(df)[names(df) == "hb_name"] <- "board_name"

  found <- check_data_contract(df, check_contract())
  problems_by_column <- stats::setNames(
    vapply(found, function(f) f$problem, character(1)),
    vapply(found, function(f) f$column, character(1))
  )

  expect_length(found, 2)
  expect_equal(problems_by_column[["hb_name"]], "missing_column")
  expect_equal(problems_by_column[["board_name"]], "unexpected_column")
})

test_that("an unexpected extra column is reported", {
  df <- good_data()
  df$extra <- 1

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "unexpected_column")
  expect_equal(found[[1]]$column, "extra")
})

test_that("the same columns present but in a different order are reported", {
  # check_data_contract() compares the two sides' column names as sets
  # elsewhere, which on its own would call this data a match, even
  # though a sidecar built from the contract would then describe the
  # data file wrongly (see write_data_contract()'s own documentation on
  # why column order is part of what a contract says).
  df <- good_data()[, c("hb_name", "year", "n")]

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "column_order_mismatch")
})

test_that("a reorder alongside a missing column reports only the missing column", {
  # A missing column already explains why the two sides' columns differ,
  # so an order mismatch is not reported on top of it.
  df <- good_data()[, c("n", "year")]

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "missing_column")
})

test_that("a column of the wrong type is reported", {
  df <- good_data()
  df$year <- as.character(df$year)

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
  expect_equal(found[[1]]$column, "year")
})

test_that("a factor satisfies a string column", {
  df <- good_data()
  df$hb_name <- factor(df$hb_name)

  expect_length(check_data_contract(df, check_contract()), 0)
})

test_that("a whole number held as R's integer type satisfies an integer column", {
  df <- good_data()
  df$year <- as.integer(df$year)

  expect_length(check_data_contract(df, check_contract()), 0)
})

test_that("a whole number held as a double satisfies an integer column", {
  df <- good_data()
  df$year <- as.double(df$year)

  expect_length(check_data_contract(df, check_contract()), 0)
})

test_that("a value with a fractional part is rejected by an integer column", {
  df <- good_data()
  df$year <- as.double(df$year) + 0.5

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
  expect_equal(found[[1]]$column, "year")
})

test_that("missing entries in an otherwise whole-number column satisfy integer", {
  df <- good_data()
  df$n <- c(1, NA)

  expect_length(check_data_contract(df, check_contract()), 0)
})

test_that("Inf is rejected by an integer column, not treated as a whole number", {
  # floor(Inf) == Inf, so a naive "value == floor(value)" test would call
  # Inf a whole number. Inf is not missing (is.na(Inf) is FALSE), so it
  # is not covered by the "missing entries satisfy integer" case above.
  df <- good_data()
  df$n <- c(1, Inf)

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
  expect_equal(found[[1]]$column, "n")
})

test_that("-Inf is rejected by an integer column, not treated as a whole number", {
  df <- good_data()
  df$n <- c(1, -Inf)

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
  expect_equal(found[[1]]$column, "n")
})

test_that("NaN in an integer column is read as missing, the same as NA", {
  # is_missing_value() (R/data_contract.R) is the one place that decides
  # what "missing" means for a column, and it already reads NaN as
  # missing because is.na(NaN) is TRUE. The type check follows that same
  # definition rather than inventing a second one, so a NaN here is
  # treated the same as the NA case above.
  df <- good_data()
  df$n <- c(1, NaN)

  expect_length(check_data_contract(df, check_contract()), 0)
})

test_that("missing values in a column that refuses them are reported", {
  df <- good_data()
  df$hb_name[1] <- NA

  found <- check_data_contract(df, check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "missing_value")
  expect_equal(found[[1]]$column, "hb_name")
})

test_that("missing values are allowed where the contract permits them", {
  df <- good_data()
  df$n[1] <- NA

  expect_length(check_data_contract(df, check_contract()), 0)
})

test_that("a string listed as meaning missing counts as missing", {
  ct <- phs_data_contract(
    name    = "A",
    columns = list(hb = phs_data_column("string", required = TRUE,
                                        null = c("", "Not known"))),
    grain              = "not_applicable",
    lowest_geography   = "not_applicable",
    disclosure_control = phs_disclosure_control("not_required")
  )
  df <- data.frame(hb = c("A", "Not known"))

  found <- check_data_contract(df, ct)

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "missing_value")
  expect_equal(found[[1]]$column, "hb")
})

test_that("a grain that does not identify one row is reported", {
  found <- check_data_contract(rbind(good_data(), good_data()), check_contract())

  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "duplicate_grain")
})

test_that("a grain of not_applicable is not checked for uniqueness", {
  ct <- phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                          grain = "not_applicable",
                          lowest_geography = "not_applicable",
                          disclosure_control = phs_disclosure_control("not_required"))

  expect_length(check_data_contract(data.frame(x = c(1L, 1L)), ct), 0)
})

# column_type_matches() switches on all seven contract types. Each one
# gets its own pair of checks here, the right R type satisfying it and
# a mismatched one being reported, so that a type quietly dropped from
# the switch shows up as a test failure rather than passing unnoticed.
# A single-column contract keeps each test to the one type it exercises.

single_column_contract <- function(type) {
  phs_data_contract(
    name    = "Types",
    columns = list(x = phs_data_column(type)),
    grain              = "not_applicable",
    lowest_geography   = "not_applicable",
    disclosure_control = phs_disclosure_control("not_required")
  )
}

test_that("an integer column accepts a whole number and rejects text", {
  ct <- single_column_contract("integer")

  expect_length(check_data_contract(data.frame(x = c(1L, 2L)), ct), 0)

  found <- check_data_contract(data.frame(x = c("1", "2")), ct)
  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
})

test_that("a number column accepts a fractional value and rejects text", {
  ct <- single_column_contract("number")

  expect_length(check_data_contract(data.frame(x = c(1.5, 2.25)), ct), 0)

  found <- check_data_contract(data.frame(x = c("1.5", "2.25")), ct)
  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
})

test_that("a string column accepts text and rejects a number", {
  ct <- single_column_contract("string")

  expect_length(check_data_contract(data.frame(x = c("a", "b")), ct), 0)

  found <- check_data_contract(data.frame(x = c(1, 2)), ct)
  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
})

test_that("a date column accepts a Date and rejects the text it was printed from", {
  ct <- single_column_contract("date")

  good <- data.frame(x = as.Date(c("2023-01-01", "2023-01-02")))
  expect_length(check_data_contract(good, ct), 0)

  found <- check_data_contract(data.frame(x = c("2023-01-01", "2023-01-02")), ct)
  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
})

test_that("a datetime column accepts a POSIXct and rejects a bare Date", {
  ct <- single_column_contract("datetime")

  good <- data.frame(x = as.POSIXct(c("2023-01-01 09:00:00", "2023-01-01 10:00:00"),
                                    tz = "UTC"))
  expect_length(check_data_contract(good, ct), 0)

  found <- check_data_contract(data.frame(x = as.Date(c("2023-01-01", "2023-01-02"))), ct)
  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
})

test_that("a boolean column accepts TRUE/FALSE and rejects a 0/1 stand-in", {
  ct <- single_column_contract("boolean")

  expect_length(check_data_contract(data.frame(x = c(TRUE, FALSE)), ct), 0)

  found <- check_data_contract(data.frame(x = c(1L, 0L)), ct)
  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
})

test_that("a gYear column accepts a year, as a number or as four digits, and rejects other text", {
  ct <- single_column_contract("gYear")

  expect_length(check_data_contract(data.frame(x = c(2023L, 2024L)), ct), 0)
  expect_length(check_data_contract(data.frame(x = c("2023", "2024")), ct), 0)

  found <- check_data_contract(data.frame(x = c("2023", "not-a-year")), ct)
  expect_length(found, 1)
  expect_equal(found[[1]]$problem, "type_mismatch")
})

test_that("a dataset with no rows still satisfies a contract it matches", {
  expect_length(check_data_contract(good_data()[0, ], check_contract()), 0)
})

test_that("every problem is reported rather than only the first", {
  df <- good_data()
  df$hb_name <- NULL
  df$year    <- as.character(df$year)
  df$extra   <- 1

  expect_gte(length(check_data_contract(df, check_contract())), 3)
})

test_that("something that is not a data frame is reported clearly", {
  expect_error(check_data_contract("not data", check_contract()), "data frame")
})

# The policy layer decides what happens next. It is not part of the check.

test_that("the default level reports rather than blocks", {
  expect_equal(phsshiny:::contract_level(), "report")
})

test_that("the level can be set to blocking through configuration", {
  withr::local_options(list(phsshiny.contract_level = "block"))

  expect_equal(phsshiny:::contract_level(), "block")
})

test_that("an unrecognised level is refused rather than silently ignored", {
  withr::local_options(list(phsshiny.contract_level = "sometimes"))

  expect_error(phsshiny:::contract_level(), "sometimes")
})

test_that("at the reporting level a mismatch is returned and nothing stops", {
  df <- good_data()
  df$hb_name <- NULL

  found <- phsshiny:::report_contract_mismatch(df, check_contract(),
                                               "admissions", "report")

  expect_gt(length(found), 0)
})

test_that("at the blocking level a mismatch raises an error naming the dataset", {
  df <- good_data()
  df$hb_name <- NULL

  expect_error(
    phsshiny:::report_contract_mismatch(df, check_contract(), "admissions", "block"),
    "admissions"
  )
})

test_that("matching data returns nothing at either level", {
  expect_length(
    phsshiny:::report_contract_mismatch(good_data(), check_contract(),
                                        "admissions", "report"), 0)
  expect_length(
    phsshiny:::report_contract_mismatch(good_data(), check_contract(),
                                        "admissions", "block"), 0)
})
