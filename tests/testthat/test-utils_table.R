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

test_that("build_table_output returns a DT output for the dt engine", {
  out <- build_table_output("my_table")
  html <- as.character(htmltools::renderTags(out)$html)
  expect_true(grepl("my_table", html, fixed = TRUE))
})

test_that("build_table_output rejects an unknown engine", {
  expect_error(build_table_output("x", engine = "nope"), "engine")
})

test_that("render_table assigns a render function to output[[id]]", {
  # An environment gives the reference semantics that a shinyoutput has,
  # without needing a running session.
  output <- new.env()
  render_table(
    output,
    id      = "tbl",
    data_fn = function() data.frame(x = 1:3)
  )
  expect_true(is.function(output[["tbl"]]))
})

test_that("render_table escapes cell content by default", {
  # A free-text column can carry markup, and an unescaped table would run
  # it on a PHS owned page. The seam therefore escapes by default,
  # matching what the data tab already does with the same data.
  output <- new.env()
  render_table(
    output,
    id      = "tbl",
    data_fn = function() data.frame(x = "<b>bold</b>")
  )
  payload <- output[["tbl"]](shiny::MockShinySession$new(), "tbl")
  payload <- paste(as.character(payload), collapse = "")
  expect_true(grepl("&lt;b&gt;", payload, fixed = TRUE))
  expect_false(grepl("<b>", payload, fixed = TRUE))
})

test_that("render_table scrolls the table sideways in the engine's own box", {
  # The engine's horizontal scrolling puts the table in a box of its own and
  # leaves the row count and the pagination outside it, so a table wider
  # than its card moves without taking its controls with it.
  output <- new.env()
  render_table(
    output,
    id      = "tbl",
    data_fn = function() data.frame(x = 1:3)
  )
  payload <- output[["tbl"]](shiny::MockShinySession$new(), "tbl")
  payload <- paste(as.character(payload), collapse = "")
  expect_match(payload, '"scrollX":true', fixed = TRUE)
})

test_that("sideways scrolling is added to a caller's own options", {
  # The seam adds to what the options function returns rather than replacing
  # it, so a caller keeps every setting it asked for.
  output <- new.env()
  render_table(
    output,
    id         = "tbl",
    data_fn    = function() data.frame(x = 1:3),
    options_fn = function(data) list(pageLength = 25L, ordering = FALSE)
  )
  payload <- output[["tbl"]](shiny::MockShinySession$new(), "tbl")
  payload <- paste(as.character(payload), collapse = "")
  expect_match(payload, '"scrollX":true', fixed = TRUE)
  expect_match(payload, '"pageLength":25', fixed = TRUE)
  expect_match(payload, '"ordering":false', fixed = TRUE)
})

test_that("a server-side table scrolls sideways too", {
  # Server-side rendering wraps the options function a second time to close
  # the search box, and sideways scrolling survives that wrapping.
  output <- new.env()
  render_table(
    output,
    id      = "tbl",
    data_fn = function() data.frame(x = 1:3),
    server  = TRUE
  )
  payload <- output[["tbl"]](shiny::MockShinySession$new(), "tbl")
  payload <- paste(as.character(payload), collapse = "")
  expect_match(payload, '"scrollX":true', fixed = TRUE)
})

test_that("render_table rejects an unknown engine", {
  expect_error(
    render_table(new.env(), "tbl", function() data.frame(x = 1),
      engine = "nope"
    ),
    "engine"
  )
})

test_that("warn_large_client_table informs above the threshold", {
  # Replace dev_inform with a stand-in that just records whether it was
  # called, rather than checking the message text. dev_inform limits how
  # often a repeated message is shown, keyed by an id, so the message
  # itself is not guaranteed to appear every time the test runs, but
  # whether the code decided to call dev_inform at all is.
  informed <- FALSE
  testthat::local_mocked_bindings(
    dev_inform = function(...) informed <<- TRUE
  )
  warn_large_client_table(data.frame(x = 1:10), threshold = 5L)
  expect_true(informed)
})

test_that("warn_large_client_table is silent at or below the threshold", {
  informed <- FALSE
  testthat::local_mocked_bindings(
    dev_inform = function(...) informed <<- TRUE
  )
  warn_large_client_table(data.frame(x = 1:3), threshold = 5L)
  expect_false(informed)
})

test_that("server-side rendering never enables the search box", {
  # The search box would send a reader's free text to the server on every
  # keystroke. Until a sanitisation seam exists that path stays closed,
  # whatever the options function asks for.
  output <- new.env()
  render_table(
    output,
    id         = "tbl",
    data_fn    = function() data.frame(x = 1:3),
    options_fn = function(data) list(searching = TRUE, dom = "ftip"),
    server     = TRUE
  )
  payload <- output[["tbl"]](shiny::MockShinySession$new(), "tbl")
  payload <- paste(as.character(payload), collapse = "")
  expect_match(payload, '"searching":false', fixed = TRUE)
  expect_match(payload, '"dom":"tip"', fixed = TRUE)
})

test_that("server-side table that asked for searching is reported", {
  # A caller's options function asking for searching on a server-side table
  # cannot be honoured (see the test above), so the override reports it via
  # dev_inform() rather than silently dropping the request.
  informed <- FALSE
  testthat::local_mocked_bindings(
    dev_inform = function(...) informed <<- TRUE
  )
  output <- new.env()
  render_table(
    output,
    id         = "tbl",
    data_fn    = function() data.frame(x = 1:3),
    options_fn = function(data) list(searching = TRUE, dom = "ftip"),
    server     = TRUE
  )
  output[["tbl"]](shiny::MockShinySession$new(), "tbl")
  expect_true(informed)
})

test_that("server-side table that did not ask for searching stays quiet", {
  # No diagnostic is warranted when the caller never asked for searching in
  # the first place.
  informed <- FALSE
  testthat::local_mocked_bindings(
    dev_inform = function(...) informed <<- TRUE
  )
  output <- new.env()
  render_table(
    output,
    id         = "tbl",
    data_fn    = function() data.frame(x = 1:3),
    options_fn = function(data) list(searching = FALSE, dom = "tip"),
    server     = TRUE
  )
  output[["tbl"]](shiny::MockShinySession$new(), "tbl")
  expect_false(informed)
})
