# A filter change shows feedback quickly rather than half a second of
# nothing. The visible part is one SCSS rule, the assistive-technology part
# is a small script that marks the enclosing card busy while an output
# recomputes. These tests lock the dependency and its attachment.

test_that("phs_busy_state_dependency returns the busy-state script", {
  dep <- phs_busy_state_dependency()
  expect_s3_class(dep, "html_dependency")
  expect_equal(dep$name, "phs-busy-state")
  expect_equal(dep$script, "phs-busy-state.js")
})

test_that("every application carries the busy-state script", {
  app <- phs_app(
    title = "Busy test",
    home_page = phs_home_page(phs_text("Welcome"))
  )
  # The built app holds its page as a request handler rather than a tag,
  # so the test asks the handler for the landing page, the same way
  # test-build_publication.R does.
  html <- app$httpHandler(list(
    PATH_INFO = "/",
    REQUEST_METHOD = "GET",
    QUERY_STRING = "",
    HTTP_HOST = "localhost",
    SERVER_NAME = "localhost",
    SERVER_PORT = "1",
    rook.url_scheme = "http"
  ))$content
  expect_true(grepl("phs-busy-state.js", html, fixed = TRUE))
})

js_dir <- system.file("www", "js", package = "phsshiny")
if (!nzchar(js_dir)) js_dir <- "../../inst/www/js"
busy_js <- readLines(file.path(js_dir, "phs-busy-state.js"), warn = FALSE)

test_that("the busy-state script marks the card, not just the output", {
  expect_true(any(grepl("shiny:recalculating", busy_js, fixed = TRUE)))
  expect_true(any(grepl("shiny:recalculated", busy_js, fixed = TRUE)))
  expect_true(any(grepl("aria-busy", busy_js, fixed = TRUE)))
  expect_true(any(grepl(".phs-card, .phs-kpi-card", busy_js, fixed = TRUE)))
})
