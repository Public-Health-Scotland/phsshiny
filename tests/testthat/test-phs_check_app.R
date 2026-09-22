# The gate a deployment pipeline calls. It answers what is declared, what
# carries a contract and what cannot be reached, without starting the
# application, and it can be told to stop at a severity so a build fails
# rather than deploying an application that would fail on a reader.

gate_frame <- function() {
  data.frame(Year = c(2023L, 2024L), Admissions = c(10L, 20L))
}

gate_contract <- function() {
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

gate_app <- function(...) {
  phs_app(
    title = "Gate test",
    home_page = phs_home_page(phs_section("S", ...))
  )
}

test_that("a built application carries what the gate needs", {
  app <- gate_app(phs_table(phs_data("Admissions", gate_frame())))
  info <- attr(app, "phs_app_info")
  expect_type(info, "list")
  expect_named(info$data, "admissions")
  expect_equal(info$summary$declared, 1L)
  expect_equal(info$summary$with_contract, 0L)
})

test_that("a declaration with no contract is a warning, not an error", {
  app <- gate_app(phs_table(phs_data("Admissions", gate_frame())))
  findings <- phs_check_app(app)
  severities <- vapply(findings, function(f) f$severity, character(1))
  expect_true("warning" %in% severities)
  expect_false("error" %in% severities)
})

test_that("a declaration with a contract raises no warning about one", {
  app <- gate_app(phs_table(
    phs_data("Admissions", gate_frame(), contract = gate_contract())
  ))
  findings <- phs_check_app(app)
  messages <- vapply(findings, function(f) f$message, character(1))
  expect_false(any(grepl("no contract", messages, fixed = TRUE)))
})

test_that("a missing file origin is an error the gate reports without starting the app", {
  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(gate_frame(), path)
  app <- gate_app(phs_table(phs_data("Admissions", path)))
  file.remove(path)
  findings <- phs_check_app(app)
  errors <- Filter(function(f) identical(f$severity, "error"), findings)
  expect_gt(length(errors), 0L)
  expect_match(errors[[1]]$message, "Admissions")
})

test_that("read_data checks rows against the contract", {
  reset_process_data_store()
  wrong <- function() data.frame(Year = 2024L)
  app <- gate_app(phs_table(
    phs_data("Admissions", wrong, contract = gate_contract())
  ))
  quiet <- phs_check_app(app, read_data = FALSE)
  expect_false(any(vapply(quiet, function(f) identical(f$severity, "error"), logical(1))))
  loud <- phs_check_app(app, read_data = TRUE)
  expect_true(any(vapply(loud, function(f) identical(f$severity, "error"), logical(1))))
})

test_that("what the gate read is not left behind for the application to use", {
  reset_process_data_store()
  wrong <- function() data.frame(Year = 2024L)
  declaration <- phs_data("Admissions", wrong, contract = gate_contract())
  app <- gate_app(phs_table(declaration))
  errors <- Filter(
    function(f) identical(f$severity, "error"),
    phs_check_app(app, read_data = TRUE)
  )
  expect_gt(length(errors), 0L)
  # Calling the gate from app.R before the application starts would
  # otherwise fill the process store with rows nothing checked, and every
  # later read on this worker would be served from there without the
  # block level ever being reached.
  withr::local_options(phsshiny.contract_level = "block")
  expect_error(read_declared_data(declaration), "Admissions")
})

test_that("a contract that cannot be read is a finding, not a failed build", {
  path <- withr::local_tempfile(fileext = ".yml")
  writeLines("this: [is not: a contract", path)
  # A deferred origin, so the build reads no rows and parses no contract.
  # Counting the contracts an application carries must not stop the build
  # here, or the gate never gets the chance to report this.
  declaration <- phs_data("Admissions", function() gate_frame(), contract = path)
  app <- expect_no_error(gate_app(phs_table(declaration)))
  errors <- Filter(
    function(f) identical(f$severity, "error"), phs_check_app(app)
  )
  expect_length(errors, 1L)
  expect_match(errors[[1]]$message, "Admissions")
})

test_that("the gate lists every mismatch even where the app is set to block", {
  reset_process_data_store()
  withr::local_options(phsshiny.contract_level = "block")
  # Two things wrong at once, so a gate that enumerates and a gate that
  # reports the read's own error are told apart by the count.
  wrong <- function() data.frame(Year = 2024L, Cases = 5L)
  app <- gate_app(phs_table(
    phs_data("Admissions", wrong, contract = gate_contract())
  ))
  errors <- Filter(
    function(f) identical(f$severity, "error"),
    phs_check_app(app, read_data = TRUE)
  )
  expect_length(errors, 2L)
  expect_true(all(grepl(
    "Admissions", vapply(errors, function(f) f$message, character(1)),
    fixed = TRUE
  )))
})

test_that("stop_on turns findings into a failure a script can act on", {
  path <- withr::local_tempfile(fileext = ".rds")
  saveRDS(gate_frame(), path)
  app <- gate_app(phs_table(phs_data("Admissions", path)))
  file.remove(path)
  expect_error(phs_check_app(app, stop_on = "error"), "error")
  # A warning-only application passes at the error severity.
  ok <- gate_app(phs_table(phs_data("Admissions", gate_frame())))
  expect_silent(invisible(phs_check_app(ok, stop_on = "error")))
  expect_error(phs_check_app(ok, stop_on = "warning"), "warning")
})

test_that("the gate refuses an object it did not build", {
  expect_error(phs_check_app(list()), "phsshiny")
})

test_that("findings print with their severity", {
  app <- gate_app(phs_table(phs_data("Admissions", gate_frame())))
  out <- utils::capture.output(print(phs_check_app(app)))
  # The severity-prefixed line, not the count line. A count line names
  # every severity whatever the findings say, so matching the word alone
  # would pass even if the finding were printed at the wrong severity.
  expect_true(any(grepl("[warning] ", out, fixed = TRUE)))
})
