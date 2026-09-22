# The page a session opens on is the page that renders first. The client
# switches the tab before Shiny binds its outputs, so only that page's
# outputs compute in the first round trip. These tests lock the parts a
# unit test can reach. The server confirms the entry page from the same
# hash and selects the tab when the client did not, a page's data is not
# read until the page asks for it, and the client script keeps the pieces
# the first-paint behaviour rests on.

two_page_app <- function(second_page_content) {
  phs_app(
    title = "Entry test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Two", second_page_content))
  )
}

test_that("the server selects the entry page when the client has not bound the tab", {
  # shiny::MockShinySession reports no bound nav input and a fixed hash of
  # "#mockhash", which is not a route, so the entry page resolves to the
  # first page and the fallback has to select it.
  selected <- NULL
  testthat::local_mocked_bindings(
    nav_select = function(id, selected = NULL, session = NULL) {
      selected <<- selected
      invisible(NULL)
    },
    .package = "bslib"
  )
  app <- two_page_app(phs_text("Two"))
  shiny::testServer(app, {
    expect_equal(selected, "home")
  })
})

test_that("a page's declared data is not read until that page asks for it", {
  reset_process_data_store()
  calls <- 0L
  frame <- data.frame(Year = 2020:2024, Value = 1:5)
  slow <- phs_data("Entry test slow origin", function() {
    calls <<- calls + 1L
    frame
  })
  app <- two_page_app(phs_section("Trend", phs_table(slow)))
  expect_equal(calls, 0L)
  shiny::testServer(app, {
    expect_equal(calls, 0L)
    rows <- phs_get_data(slow, session, page_id = "two")
    shiny::isolate(rows())
    expect_equal(calls, 1L)
  })
})

js_dir <- system.file("www", "js", package = "phsshiny")
if (!nzchar(js_dir)) js_dir <- "../../inst/www/js"
router_js <- readLines(file.path(js_dir, "phs-router.js"), warn = FALSE)
navbar_js <- readLines(file.path(js_dir, "phs-navbar.js"), warn = FALSE)

test_that("the router switches to the entry tab at document-ready", {
  expect_true(any(grepl("function activateEntryTab", router_js, fixed = TRUE)))
  expect_true(any(grepl(
    'document.addEventListener("DOMContentLoaded", activateEntryTab)',
    router_js,
    fixed = TRUE
  )))
})

test_that("a page id from the URL is checked before it reaches a selector", {
  # The hash is user-controlled. The router refuses anything outside the
  # id-safe alphabet before building a selector from it. The check is
  # scoped to the entry-tab switch and ordered against the first selector
  # built there, so the guard cannot drift away from the interpolation it
  # protects while the pattern survives in a comment somewhere else.
  starts <- grep("function activateEntryTab", router_js, fixed = TRUE)
  expect_length(starts, 1L)
  ends <- grep(
    'document.addEventListener("DOMContentLoaded", activateEntryTab)',
    router_js,
    fixed = TRUE
  )
  expect_length(ends, 1L)
  body <- router_js[starts[[1]]:ends[[1]]]

  guard_at <- grep("^[A-Za-z0-9_-]+$", body, fixed = TRUE)
  guard_at <- guard_at[grepl(".test(pageId)", body[guard_at], fixed = TRUE)]
  selector_at <- grep("querySelector(", body, fixed = TRUE)

  expect_gt(length(guard_at), 0L)
  expect_gt(length(selector_at), 0L)
  expect_lt(guard_at[[1]], selector_at[[1]])

  # A card can carry a tabset of its own, so the panes the switch moves
  # are looked up through the tabset id the navbar shares with its own
  # .tab-content. A document-wide pane selector would close a chart's
  # Chart / Data tabs along with the page it was switching away from.
  expect_true(any(grepl(".tab-content[data-tabsetid=", body, fixed = TRUE)))
  expect_false(any(grepl(
    '".tab-content > .tab-pane.active"',
    body,
    fixed = TRUE
  )))

  # bslib's compatibility layer reads a list item carrying the active
  # class as Bootstrap 3 markup and then resolves every later tab switch
  # from the link's href, which this router rewrites to a route, so the
  # switch touches the link and the pane and never a list item.
  expect_false(any(grepl('"LI"', body, fixed = TRUE)))
})

test_that("the connect handler no longer navigates for the initial hash", {
  connected_from <- grep('"shiny:connected"', router_js, fixed = TRUE)
  expect_length(connected_from, 1L)
  after_connect <- router_js[connected_from[[1]]:length(router_js)]
  expect_false(any(grepl("navigateToHash()", after_connect, fixed = TRUE)))
  expect_false(any(grepl("NAV_GOTO_INPUT", after_connect, fixed = TRUE)))
})

test_that("the focus-suppression flag is gone", {
  expect_false(any(grepl("__phsSuppressFocusMove", router_js, fixed = TRUE)))
  expect_false(any(grepl("__phsSuppressFocusMove", navbar_js, fixed = TRUE)))
})
