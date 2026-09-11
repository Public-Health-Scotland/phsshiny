# Two components showing one dataset share one read and, on one page,
# one filtered bundle. That is what "held once per session" means.

frame <- data.frame(hb = c("A", "B", "C"), n = 1:3)

# The process store outlives a single test file, so clear it on the way
# out and leave the next file with an empty one.
withr::defer(reset_process_data_store())

test_that("validate_data_arg() accepts a declaration and still rejects other shapes", {
  d <- phs_data("Adm", frame)
  expect_invisible(validate_data_arg(d, "data"))
  expect_error(validate_data_arg("adm", "data"), "phs_data")
  expect_error(validate_data_arg(42, "data"), "data frame")
})

test_that("a bare pin source names the wrapper it is missing", {
  expect_error(
    validate_data_arg(phs_pin_source("board", "adm"), "data"),
    "pin source. Wrap it in phs_data"
  )
})

test_that("data components store the declaration they are given", {
  d <- phs_data("Adm", frame)
  expect_identical(phs_table(d)$data, d)
  expect_identical(phs_kpi(d, column = "n", calc = "sum", title = "N")$data, d)
  expect_identical(phs_chart(d, function(data) plot(data$n), alt_text = "x")$data, d)
})

test_that("phs_custom() records a declaration and metadata without reading them", {
  d <- phs_data("Adm", frame)
  m <- phs_data_metadata(title = "Adm")
  x <- phs_custom(ui = htmltools::div(), data = d, metadata = m)
  expect_identical(x$data, d)
  expect_identical(x$metadata, m)
  expect_error(phs_custom(ui = htmltools::div(), data = "adm"), "phs_data")
  expect_null(phs_custom(ui = htmltools::div())$data)
})

test_that("resolve_component_data() returns a frame for every accepted shape", {
  expect_identical(resolve_component_data(frame), frame)
  expect_identical(resolve_component_data(function() frame), frame)
  expect_identical(resolve_component_data(phs_data("Adm", frame)), frame)
})

test_that("two components sharing one frame on one page share one bundle", {
  session <- shiny::MockShinySession$new()
  ctx <- list(page_id = "p1")
  b1 <- make_filtered_bundle(frame, "all", ctx)(session)
  b2 <- make_filtered_bundle(frame, "all", ctx)(session)
  expect_identical(b1, b2)
  other <- make_filtered_bundle(data.frame(hb = "Z"), "all", ctx)(session)
  expect_false(identical(b1, other))
})

test_that("the same data on two pages is two bundles", {
  session <- shiny::MockShinySession$new()
  b1 <- make_filtered_bundle(frame, "all", list(page_id = "p1"))(session)
  b2 <- make_filtered_bundle(frame, "all", list(page_id = "p2"))(session)
  expect_false(identical(b1, b2))
})

test_that("a component with its own control panel gets its own bundle", {
  session <- shiny::MockShinySession$new()
  shared <- make_filtered_bundle(frame, "all", list(page_id = "p1"))(session)
  own <- make_filtered_bundle(frame, "all", list(page_id = "p1", component_id = "comp_x"))(session)
  expect_false(identical(shared, own))
})

test_that("a declaration's origin is read once for a session however many components hold it", {
  calls <- 0L
  d <- phs_data("Lazy", function() {
    calls <<- calls + 1L
    frame
  })
  session <- shiny::MockShinySession$new()
  b1 <- make_filtered_bundle(d, "all", list(page_id = "p1"))(session)
  b2 <- make_filtered_bundle(d, "all", list(page_id = "p2"))(session)
  shiny::isolate({
    b1()
    b2()
  })
  expect_equal(calls, 1L)

  # A second session on the same worker reads the process store, not the
  # origin, which is what "once per process" buys over "once per session".
  other_session <- shiny::MockShinySession$new()
  b3 <- make_filtered_bundle(d, "all", list(page_id = "p1"))(other_session)
  shiny::isolate(b3())
  expect_equal(calls, 1L)
})
