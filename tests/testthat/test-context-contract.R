# App-level context fields must reach leaf materialisers.
#
# materialise.phs_page and materialise.phs_dashboard narrow the parent
# context for their children. Narrowing must override page-specific keys
# while preserving everything the app set. Rebuilding the context from
# scratch silently drops app-level fields, which is invisible at runtime
# because the consequence is a NULL, not an error.

# A leaf descriptor that records the context it was materialised with.
capture_ctx <- function(store) {
  structure(
    list(store = store),
    class = c("phs_ctx_probe", "phs_content")
  )
}

materialise.phs_ctx_probe <- function(x, ns = shiny::NS(NULL),
                                      context = list(), ...) {
  x$store$seen <- context
  phsshiny:::materialised(htmltools::tags$div(), NULL)
}

test_that("phs_page passes app-level context fields through to children", {
  store <- new.env(parent = emptyenv())
  registerS3method("materialise", "phs_ctx_probe", materialise.phs_ctx_probe,
    envir = asNamespace("phsshiny")
  )

  page <- phs_page("Summary", capture_ctx(store))

  phsshiny:::materialise(page, context = list(
    page_index    = 1L,
    config        = list(),
    app_meta      = list(title = "Test app"),
    app_title     = "Test app",
    app_data      = list(admissions = phs_data("Admissions", data.frame(n = 1))),
    sentinel_key  = "app-level-value"
  ))

  expect_equal(store$seen$sentinel_key, "app-level-value")
  expect_equal(store$seen$app_title, "Test app")
  expect_equal(store$seen$app_meta$title, "Test app")
  # The registry of declared datasets is app-level, so a leaf inside a page
  # reads the same list the builder collected.
  expect_equal(names(store$seen$app_data), "admissions")
})

# Kept deliberately alongside the pass-through test above. It locks the
# *override* half of the narrowing contract, and would fail if page_id
# stopped being overridden, so it should not be deleted as a
# near-duplicate.
test_that("phs_page still overrides page-specific context keys", {
  store <- new.env(parent = emptyenv())
  registerS3method("materialise", "phs_ctx_probe", materialise.phs_ctx_probe,
    envir = asNamespace("phsshiny")
  )

  page <- phs_page("Summary", capture_ctx(store))

  phsshiny:::materialise(page, context = list(
    page_index = 1L,
    config = list(),
    page_id = "some-other-page",
    section_index = 99L
  ))

  expect_equal(store$seen$page_id, "summary")
  expect_equal(store$seen$section_index, 1L)
})

test_that("phs_dashboard passes app-level context fields through to children", {
  store <- new.env(parent = emptyenv())
  registerS3method("materialise", "phs_ctx_probe", materialise.phs_ctx_probe,
    envir = asNamespace("phsshiny")
  )

  dash <- phs_dashboard("Overview", capture_ctx(store))

  phsshiny:::materialise(dash, context = list(
    page_index   = 1L,
    config       = list(),
    app_data     = list(admissions = phs_data("Admissions", data.frame(n = 1))),
    sentinel_key = "app-level-value"
  ))

  expect_equal(store$seen$sentinel_key, "app-level-value")
  expect_true(isTRUE(store$seen$on_dashboard_grid))
  # The registry of declared datasets is app-level, so a leaf inside a
  # dashboard reads the same list the builder collected.
  expect_equal(names(store$seen$app_data), "admissions")
})

# materialised() is the single constructor every materialise() method
# returns through (see R/materialise.R). Its only behavioural addition
# over a hand-rolled list(ui=, server=, page_id=, route=) is the
# `route <- route %||% page_id` fallback, plus omitting page_id/route/
# child_pages entirely when they are not supplied. Test that behaviour
# directly here rather than indirectly through a caller, so it stays
# pinned regardless of which descriptor happens to exercise it.
test_that("materialised() applies the route/page_id/child_pages contract", {
  # route defaults to page_id when route is omitted
  res <- phsshiny:::materialised(htmltools::tags$div(), NULL, page_id = "summary")
  expect_equal(res$route, "summary")

  # an explicit route is preserved, not overwritten by the default
  res <- phsshiny:::materialised(htmltools::tags$div(), NULL,
    page_id = "summary", route = "topic/summary"
  )
  expect_equal(res$route, "topic/summary")

  # page_id and route are both absent when page_id is not supplied
  res <- phsshiny:::materialised(htmltools::tags$div(), NULL)
  expect_false("page_id" %in% names(res))
  expect_false("route" %in% names(res))

  # child_pages appears only when supplied
  res <- phsshiny:::materialised(htmltools::tags$div(), NULL, page_id = "t")
  expect_false("child_pages" %in% names(res))

  res <- phsshiny:::materialised(htmltools::tags$div(), NULL,
    page_id = "t",
    child_pages = list(list(ui = "a"))
  )
  expect_true("child_pages" %in% names(res))
})

# Structural guard, not a behavioural one. materialise.phs_dashboard computes
# route as `x$route %||% x$id %||% generate_route_path(...)`, and
# generate_route_path() always returns a non-empty slug - so `route` is
# never NULL on this path and the `route <- route %||% page_id` fallback
# inside materialised() never fires. A hand-rolled
# `list(ui=, server=, page_id=, route=)` would therefore produce an
# observationally identical result to routing through materialised() for
# every input this file can construct. The only real payoff of going
# through materialised() is structural. A future field added to
# materialised() (see R/materialise.R) is picked up by the dashboard path
# automatically instead of silently missing it. That can only be locked
# at the source level, so this test reads the deparsed body rather than
# asserting on output shape.
test_that("materialise.phs_dashboard returns through the materialised() constructor", {
  src <- deparse(body(phsshiny:::materialise.phs_dashboard))
  expect_true(
    any(grepl("materialised(", src, fixed = TRUE)),
    info = paste(
      "materialise.phs_dashboard must return via materialised(),",
      "not a hand-rolled list(ui=, server=, page_id=, route=)"
    )
  )
})
