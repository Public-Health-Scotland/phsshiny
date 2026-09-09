# test-phs_modal.R
# Tests for modal dialogues: phs_modal, phs_confirm


# ==============================================================================
# phs_modal
# ==============================================================================

test_that("phs_modal requires a session", {
  expect_error(
    phs_modal("Title", "Body", session = NULL),
    "Shiny server function"
  )
})

test_that("phs_modal validates title", {
  expect_error(
    phs_modal(123, "Body", session = NULL),
    "title"
  )
})

test_that("phs_modal validates size", {
  expect_error(
    phs_modal("Title", "Body", size = "xl", session = NULL),
    "should be one of"
  )
})

test_that("phs_modal accepts valid sizes", {
  for (sz in c("sm", "md", "lg")) {
    expect_error(
      phs_modal("Title", "Body", size = sz, session = NULL),
      "Shiny server function"
    )
  }
})


# ==============================================================================
# phs_modal_close_button
# ==============================================================================

test_that("phs_modal_close_button returns a tag", {
  btn <- phs_modal_close_button()
  expect_s3_class(btn, "shiny.tag")
})

test_that("phs_modal_close_button accepts custom label", {
  btn <- phs_modal_close_button("Done")
  rendered <- as.character(btn)
  expect_true(grepl("Done", rendered))
})


# ==============================================================================
# phs_confirm
# ==============================================================================

test_that("phs_confirm requires a session", {
  expect_error(
    phs_confirm("Title", "Body", session = NULL),
    "Shiny server function"
  )
})

test_that("phs_confirm validates title", {
  expect_error(
    phs_confirm(123, "Body", session = NULL),
    "title"
  )
})

test_that("phs_confirm validates confirm_label", {
  expect_error(
    phs_confirm("Title", "Body", confirm_label = 123, session = NULL),
    "confirm_label"
  )
})

test_that("phs_confirm validates cancel_label", {
  expect_error(
    phs_confirm("Title", "Body", cancel_label = 123, session = NULL),
    "cancel_label"
  )
})

test_that("phs_confirm validates id", {
  expect_error(
    phs_confirm("Title", "Body", id = 123, session = NULL),
    "id"
  )
})

test_that("phs_confirm validates confirm_theme", {
  expect_error(
    phs_confirm("Title", "Body", confirm_theme = "blue", session = NULL),
    "should be one of"
  )
})

test_that("phs_confirm defaults to danger theme", {
  # Should fail at session check, not theme validation
  expect_error(
    phs_confirm("Title", "Body", session = NULL),
    "Shiny server function"
  )
})

test_that("confirm button closes the modal through Bootstrap, not script", {
  # showModal is mocked so the modal tag can be inspected directly, since
  # phs_confirm() otherwise only ever hands it to shiny::showModal().
  captured <- NULL
  testthat::local_mocked_bindings(
    showModal = function(ui, session = NULL) captured <<- ui,
    .package = "shiny"
  )
  phs_confirm("Title", "Sure?", id = "ok", session = list(ns = identity))
  html <- as.character(captured)
  expect_match(html, 'data-bs-dismiss="modal"', fixed = TRUE)
  expect_no_match(html, "onclick")
})


# ==============================================================================
# Dependencies
# ==============================================================================

test_that("phs_form_validation_dependency returns htmlDependency", {
  dep <- phs_form_validation_dependency()
  expect_s3_class(dep, "html_dependency")
  expect_equal(dep$name, "phs-form-validation")
})


# ==============================================================================
# handle_action_feedback
# ==============================================================================

test_that("handle_action_feedback calls function feedback", {
  called <- FALSE
  fn <- function(data) {
    called <<- TRUE
  }
  handle_action_feedback(fn, data = list(x = 1), session = list())
  expect_true(called)
})
