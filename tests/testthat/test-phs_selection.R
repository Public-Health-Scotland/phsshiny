# Tests for the selection model helpers (R/phs_selection.R).
#
# These run without a real Shiny session by constructing a minimal fake
# session with a userData environment and (where needed) stubbed update
# helpers. They cover registry mechanics, type validation, read fallbacks,
# and dispatcher routing — not the reactive plumbing itself, which is
# exercised by the materialiser integration tests.

fake_session <- function() {
  self_env <- new.env(parent = emptyenv())
  session <- structure(
    list(
      userData = new.env(parent = emptyenv()),
      sendInputMessage = function(id, message) {
        self_env$last_message <- list(id = id, message = message)
      }
    ),
    class = "ShinySession"
  )
  # Exposes the captured message so tests can assert on the last
  # sendInputMessage() call (e.g. for the "tree-select" dispatch path).
  attr(session, "self_env") <- self_env
  session
}

test_that("register_slot stores metadata in session$userData", {
  s <- fake_session()
  register_slot("k", type = "flat", scope = "page",
                    default = "x", session = s)
  reg <- s$userData[[".phs_slot_registry"]]
  expect_true(!is.null(reg))
  expect_equal(reg$k$type, "flat")
  expect_equal(reg$k$scope, "page")
  expect_equal(reg$k$default, "x")
})

test_that("register_slot validates type and scope", {
  s <- fake_session()
  expect_error(register_slot("k", type = "weird", scope = "page",
                                 session = s))
  expect_error(register_slot("k", type = "flat", scope = "weird",
                                 session = s))
})

test_that("register_slot validates input_type when provided", {
  s <- fake_session()
  expect_error(register_slot(
    "k", type = "flat", scope = "page",
    input_id = "x", input_type = "carousel",
    session = s
  ))
})

test_that("read_selection returns the slot reactive's value", {
  s <- fake_session()
  s$userData$k <- function() "hello"
  expect_equal(read_selection("k", session = s), "hello")
})

test_that("read_selection returns the explicit default for unset slots", {
  s <- fake_session()
  expect_equal(read_selection("missing", default = "fallback",
                                  session = s),
               "fallback")
})

test_that("read_selection falls back to registered default when slot empty", {
  s <- fake_session()
  register_slot("k", type = "flat", scope = "page",
                    default = "fallback", session = s)
  expect_equal(read_selection("k", session = s), "fallback")
})

test_that("read_selection prefers explicit default over registered default", {
  s <- fake_session()
  register_slot("k", type = "flat", scope = "page",
                    default = "registered", session = s)
  expect_equal(read_selection("k", default = "explicit", session = s),
               "explicit")
})

test_that("set_selection warns when slot unregistered", {
  s <- fake_session()
  expect_warning(set_selection("nope", "x", session = s),
                 "not registered")
})

test_that("set_selection no-ops when no input binding registered", {
  s <- fake_session()
  register_slot("k", type = "flat", scope = "page", session = s)
  # No input_id / input_type — should silently no-op (no warning).
  expect_silent(set_selection("k", "v", session = s))
})

test_that(".validate_slot_value enforces flat", {
  expect_silent(phsshiny:::.validate_slot_value("flat", c("a", "b")))
  expect_silent(phsshiny:::.validate_slot_value("flat", 1L))
  expect_silent(phsshiny:::.validate_slot_value("flat", NULL))
  expect_error(phsshiny:::.validate_slot_value("flat", list(1, 2)))
})

test_that(".validate_slot_value enforces scoped shape", {
  expect_silent(phsshiny:::.validate_slot_value(
    "scoped", list(level = "hb", value = "x")
  ))
  expect_silent(phsshiny:::.validate_slot_value("scoped", NULL))
  expect_error(phsshiny:::.validate_slot_value("scoped", list(a = 1, b = 2)))
})

test_that(".validate_slot_value enforces range two-element", {
  expect_silent(phsshiny:::.validate_slot_value("range", c(1, 10)))
  expect_silent(phsshiny:::.validate_slot_value("range", NULL))
  expect_error(phsshiny:::.validate_slot_value("range", c(1, 2, 3)))
})

test_that(".validate_slot_value treats custom as opaque", {
  expect_silent(phsshiny:::.validate_slot_value("custom",
                                                 list(anything = 1)))
  expect_silent(phsshiny:::.validate_slot_value("custom", "any"))
})

test_that("list_slots returns the registry, optionally filtered", {
  s <- fake_session()
  register_slot("a", type = "flat", scope = "global", session = s)
  register_slot("b", type = "flat", scope = "page",   session = s)
  register_slot("c", type = "range", scope = "page",  session = s)
  expect_equal(length(list_slots(session = s)), 3)
  expect_equal(length(list_slots("page", session = s)), 2)
  expect_equal(length(list_slots("global", session = s)), 1)
})

test_that("helpers tolerate no session (return-without-error)", {
  expect_invisible(register_slot("k", type = "flat", scope = "page",
                                     session = NULL))
  expect_null(read_selection("k", session = NULL))
  expect_invisible(set_selection("k", "v", session = NULL))
  expect_equal(list_slots(session = NULL), list())
})
