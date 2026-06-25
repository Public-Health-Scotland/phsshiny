# Tests for the table-engine seam (R/utils_table.R) and the phs_table
# `server` argument, defaults table render client-side.

test_that("phs_table defaults to client-side rendering", {
  expect_false(phs_table(data.frame(x = 1:3))$server)
})

test_that("phs_table server = TRUE is opt-in and stored", {
  expect_true(phs_table(data.frame(x = 1:3), server = TRUE)$server)
})

test_that("phs_table validates server as a logical", {
  expect_error(phs_table(data.frame(x = 1:3), server = "yes"), "server")
})

test_that("phs_table_output returns a DT output for the dt engine", {
  out <- phs_table_output("my_table")
  html <- as.character(htmltools::renderTags(out)$html)
  expect_true(grepl("my_table", html, fixed = TRUE))
})

test_that("phs_table_output rejects an unknown engine", {
  expect_error(phs_table_output("x", engine = "nope"), "engine")
})

test_that("phs_render_table assigns a render function to output[[id]]", {
  # An environment gives the reference semantics that a shinyoutput has,
  # without needing a running session - the shinyoutput guard is skipped.
  output <- new.env()
  phs_render_table(
    output,
    id      = "tbl",
    data_fn = function() data.frame(x = 1:3)
  )
  expect_true(is.function(output[["tbl"]]))
})

test_that("phs_render_table rejects an unknown engine", {
  expect_error(
    phs_render_table(new.env(), "tbl", function() data.frame(x = 1),
                     engine = "nope"),
    "engine"
  )
})

test_that("warn_large_client_table informs above the threshold", {
  # Mock phs_dev_inform rather than asserting on the emitted message:
  # phs_dev_inform throttles by frequency id, so message emission is not
  # deterministic across a test session. The decision to inform is.
  informed <- FALSE
  testthat::local_mocked_bindings(
    phs_dev_inform = function(...) informed <<- TRUE
  )
  warn_large_client_table(data.frame(x = 1:10), threshold = 5L)
  expect_true(informed)
})

test_that("warn_large_client_table is silent at or below the threshold", {
  informed <- FALSE
  testthat::local_mocked_bindings(
    phs_dev_inform = function(...) informed <<- TRUE
  )
  warn_large_client_table(data.frame(x = 1:3), threshold = 5L)
  expect_false(informed)
})
