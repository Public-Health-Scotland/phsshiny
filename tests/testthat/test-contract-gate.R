# A dataset that carries a contract is checked against it when its rows
# are read, once per process for a deferred origin and once at build for
# a frame. What a mismatch does is a policy: at the report level the
# developer is told and the application carries on, at the block level it
# stops with the dataset named. A reader is told nothing at either level.

matching_frame <- function() {
  data.frame(
    Year = c(2023L, 2024L),
    Admissions = c(10L, 20L),
    stringsAsFactors = FALSE
  )
}

two_column_contract <- function() {
  phs_data_contract(
    name = "Admissions",
    columns = list(
      Year = phs_data_column("gYear"),
      Admissions = phs_data_column("integer")
    ),
    grain = "Year",
    lowest_geography = "S92",
    disclosure_control = phs_disclosure_control("not_required")
  )
}

test_that("a dataset matching its contract is read with nothing reported", {
  reset_process_data_store()
  d <- phs_data("Admissions", matching_frame, contract = two_column_contract())
  expect_silent(rows <- read_declared_data(d))
  expect_equal(nrow(rows), 2L)
})

test_that("a mismatch at the report level tells the developer and returns the data", {
  reset_process_data_store()
  withr::local_options(phsshiny.dev_mode = TRUE, phsshiny.contract_level = "report")
  wrong <- function() data.frame(Year = 2024L, stringsAsFactors = FALSE)
  d <- phs_data("Admissions", wrong, contract = two_column_contract())
  expect_message(rows <- read_declared_data(d), "Admissions")
  expect_equal(nrow(rows), 1L)
})

test_that("a mismatch at the block level stops and names the dataset", {
  reset_process_data_store()
  withr::local_options(phsshiny.contract_level = "block")
  wrong <- function() data.frame(Year = 2024L, stringsAsFactors = FALSE)
  d <- phs_data("Admissions", wrong, contract = two_column_contract())
  expect_error(read_declared_data(d), "Admissions")
  # The blocked rows are not left in the process store, so the next
  # session on this worker is stopped as well rather than served data
  # that failed its contract.
  expect_false(process_data_store()$exists(origin_cache_key(d)))
})

test_that("every mismatching dataset is reported, not just the first", {
  reset_process_data_store()
  withr::local_options(phsshiny.dev_mode = TRUE, phsshiny.contract_level = "report")
  wrong <- function() data.frame(Year = 2024L, stringsAsFactors = FALSE)
  # Two names no other test reports on, because the diagnostic is held
  # back after its first appearance for a given name and the state that
  # records that lasts as long as the process.
  first <- phs_data("Outpatients", wrong, contract = two_column_contract())
  second <- phs_data("Discharges", wrong, contract = two_column_contract())
  expect_message(read_declared_data(first), "Outpatients")
  # A throttle shared between datasets would leave every dataset after
  # the first in a process unreported.
  expect_message(read_declared_data(second), "Discharges")
})

test_that("a deferred origin is checked once per process", {
  reset_process_data_store()
  withr::local_options(phsshiny.dev_mode = TRUE, phsshiny.contract_level = "report")
  calls <- 0L
  wrong <- function() {
    calls <<- calls + 1L
    data.frame(Year = 2024L, stringsAsFactors = FALSE)
  }
  d <- phs_data("Admissions", wrong, contract = two_column_contract())
  suppressMessages(read_declared_data(d))
  # The second read comes from the process store, so the origin is not
  # called again and the mismatch is not reported a second time.
  expect_silent(read_declared_data(d))
  expect_equal(calls, 1L)
  # Raising the level proves the second read checks nothing rather than
  # merely saying nothing. A check on every access would stop here, and
  # the developer diagnostic alone cannot show the difference because it
  # is held back after its first appearance.
  withr::local_options(phsshiny.contract_level = "block")
  expect_equal(nrow(read_declared_data(d)), 1L)
})

test_that("a frame origin is checked when the application is built", {
  withr::local_options(phsshiny.contract_level = "block")
  wrong <- data.frame(Year = 2024L, stringsAsFactors = FALSE)
  d <- phs_data("Admissions", wrong, contract = two_column_contract())
  expect_error(
    phs_app(
      title = "Gate test",
      home_page = phs_home_page(phs_section("S", phs_table(d)))
    ),
    "Admissions"
  )
})

test_that("a declaration with no contract checks nothing", {
  reset_process_data_store()
  withr::local_options(phsshiny.contract_level = "block")
  d <- phs_data("Admissions", function() data.frame(Anything = 1L))
  expect_silent(read_declared_data(d))
})

test_that("a sidecar contract that was never written checks nothing", {
  reset_process_data_store()
  withr::local_options(phsshiny.contract_level = "block")
  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(data.frame(Anything = 1L), path)
  # phs_data() resolves a file origin to a contract beside it. That file
  # does not exist here, which is a level-two application rather than a
  # fault.
  d <- phs_data("Admissions", path)
  expect_silent(read_declared_data(d))
})

test_that("a contract file that cannot be read names the dataset", {
  reset_process_data_store()
  path <- withr::local_tempfile(fileext = ".yml")
  writeLines("this: [is not: a contract", path)
  d <- phs_data("Admissions", function() matching_frame(), contract = path)
  expect_error(read_declared_data(d), "Admissions")
})
