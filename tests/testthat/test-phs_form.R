# test-phs_form.R
# Tests for form container and structural descriptor constructors

# ==============================================================================
# phs_form
# ==============================================================================

test_that("phs_form creates correct S3 class", {
  form <- phs_form(
    id = "test",
    phs_input_text("Name")
  )
  expect_s3_class(form, "phs_form")
  expect_s3_class(form, "phs_content")
})

test_that("phs_form stores all properties", {
  on_sub <- function(values, action) NULL
  validation <- list(function(all_values) NULL)

  form <- phs_form(
    id = "myform",
    phs_input_text("Name"),
    on_submit = on_sub,
    validation = validation,
    auto_save = TRUE,
    title = "My Form",
    description = "A test form"
  )

  expect_equal(form$id, "myform")
  # 1 explicit child + 1 auto-injected phs_form_actions
  expect_length(form$children, 2)
  expect_identical(form$on_submit, on_sub)
  expect_identical(form$validation, validation)
  expect_true(form$auto_save)
  expect_equal(form$title, "My Form")
  expect_equal(form$description, "A test form")
})

test_that("phs_form accepts multiple children types", {
  form <- phs_form(
    id = "test",
    phs_input_text("Name"),
    phs_form_section(
      "Details",
      phs_input_textarea("Description")
    ),
    phs_form_actions(submit = "Go")
  )
  expect_length(form$children, 3)
  expect_s3_class(form$children[[1]], "phs_input")
  expect_s3_class(form$children[[2]], "phs_form_section")
  expect_s3_class(form$children[[3]], "phs_form_actions")
})

test_that("phs_form auto-injects phs_form_actions when not provided", {
  form <- phs_form(
    id = "test",
    phs_input_text("Name")
  )
  # Should have 2 children: the input + auto-injected actions
  has_actions <- any(vapply(form$children, inherits, logical(1), "phs_form_actions"))
  expect_true(has_actions)
})

test_that("phs_form does not duplicate actions when already provided", {
  form <- phs_form(
    id = "test",
    phs_input_text("Name"),
    phs_form_actions(submit = "Go")
  )
  action_count <- sum(vapply(form$children, inherits, logical(1), "phs_form_actions"))
  expect_equal(action_count, 1)
})

test_that("phs_form accepts phs_action as on_submit", {
  form <- phs_form(
    id = "test",
    phs_input_text("Name"),
    on_submit = phs_action(
      api_call = list(method = "POST", endpoint = "/test")
    )
  )
  expect_s3_class(form$on_submit, "phs_action")
})

test_that("phs_form accepts function-valued fields", {
  form <- phs_form(
    id = "test",
    phs_input_text("Name", value = function(session) "loaded")
  )
  # The function is stored in the child's value
  expect_true(is.function(form$children[[1]]$value))
})

test_that("phs_form rejects non-string id", {
  expect_error(phs_form(id = 123, phs_input_text("X")), "id")
  expect_error(phs_form(id = NULL, phs_input_text("X")), "id")
})

test_that("phs_form rejects invalid on_submit", {
  expect_error(
    phs_form(id = "test", phs_input_text("X"), on_submit = "bad"),
    "on_submit"
  )
})

test_that("phs_form rejects invalid validation", {
  expect_error(
    phs_form(id = "test", phs_input_text("X"), validation = "bad"),
    "validation"
  )
  expect_error(
    phs_form(id = "test", phs_input_text("X"), validation = list("not a function")),
    "validation"
  )
})

test_that("phs_form rejects invalid children", {
  # Unnamed positional wrong type — class-mismatch message
  expect_error(
    phs_form(id = "test", "not a descriptor"),
    "phs_input"
  )
  expect_error(
    phs_form(id = "test", phs_text("markdown")),
    "phs_input"
  )
})

test_that("phs_form gives actionable error for mistyped parameter names", {
  # Named atomic child → specific message identifying the argument name
  err <- tryCatch(
    phs_form(id = "test", success_messagdee = "oops", phs_input_text("X")),
    error = function(e) conditionMessage(e)
  )
  expect_match(err, "unrecognised argument name")
  expect_match(err, "'success_messagdee'")
  expect_match(err, '"oops"')
  # "Did you mean?" suggestion from approximate match
  expect_match(err, "Did you mean")
  expect_match(err, "'success_message'")
})


# ==============================================================================
# phs_form_section
# ==============================================================================

test_that("phs_form_section creates correct S3 class", {
  section <- phs_form_section(
    "Contact",
    phs_input_text("Email")
  )
  expect_s3_class(section, "phs_form_section")
  expect_s3_class(section, "phs_descriptor")
})

test_that("phs_form_section stores properties", {
  section <- phs_form_section("Contact",
    phs_input_text("Email"),
    description = "Enter your contact details"
  )
  expect_equal(section$title, "Contact")
  expect_length(section$children, 1)
  expect_equal(section$description, "Enter your contact details")
})

test_that("phs_form_section rejects non-string title", {
  expect_error(phs_form_section(123), "title")
})


# ==============================================================================
# phs_form_step
# ==============================================================================

test_that("phs_form_step creates correct S3 class", {
  step <- phs_form_step(
    "Step 1",
    phs_input_text("Name")
  )
  expect_s3_class(step, "phs_form_step")
  expect_s3_class(step, "phs_descriptor")
})

test_that("phs_form_step stores all properties", {
  step <- phs_form_step("Details",
    phs_input_text("Name"),
    description = "Fill in the details",
    icon = "pencil"
  )
  expect_equal(step$title, "Details")
  expect_length(step$children, 1)
  expect_equal(step$description, "Fill in the details")
  expect_equal(step$icon, "pencil")
})

test_that("phs_form_step rejects non-string title", {
  expect_error(phs_form_step(NULL), "title")
})


# ==============================================================================
# phs_form_actions
# ==============================================================================

test_that("phs_form_actions creates correct S3 class", {
  actions <- phs_form_actions()
  expect_s3_class(actions, "phs_form_actions")
  expect_s3_class(actions, "phs_descriptor")
})

test_that("phs_form_actions stores defaults", {
  actions <- phs_form_actions()
  expect_equal(actions$submit_label, "Submit")
  expect_null(actions$reset_label)
  expect_null(actions$submit_icon)
  expect_equal(actions$align, "right")
})

test_that("phs_form_actions resolves TRUE submit to default label", {
  actions <- phs_form_actions(submit = TRUE)
  expect_equal(actions$submit_label, "Submit")
})

test_that("phs_form_actions resolves string submit to custom label", {
  actions <- phs_form_actions(submit = "Register")
  expect_equal(actions$submit_label, "Register")
})

test_that("phs_form_actions resolves TRUE reset to default label", {
  actions <- phs_form_actions(reset = TRUE)
  expect_equal(actions$reset_label, "Clear form")
})

test_that("phs_form_actions resolves string reset to custom label", {
  actions <- phs_form_actions(reset = "Reset All")
  expect_equal(actions$reset_label, "Reset All")
})

test_that("phs_form_actions stores custom values", {
  actions <- phs_form_actions(
    submit = "Register",
    reset = "Clear",
    submit_icon = "send",
    align = "center"
  )
  expect_equal(actions$submit_label, "Register")
  expect_equal(actions$reset_label, "Clear")
  expect_equal(actions$submit_icon, "send")
  expect_equal(actions$align, "center")
})

test_that("phs_form_actions rejects invalid submit", {
  expect_error(phs_form_actions(submit = FALSE), "submit")
  expect_error(phs_form_actions(submit = 123), "submit")
})

test_that("phs_form_actions rejects invalid reset", {
  expect_error(phs_form_actions(reset = 123), "reset")
})

test_that("phs_form_actions rejects invalid align", {
  expect_error(phs_form_actions(align = "top"), "align")
})


# ==============================================================================
# phs_action
# ==============================================================================

test_that("phs_action creates correct S3 class", {
  action <- phs_action()
  expect_s3_class(action, "phs_action")
  expect_s3_class(action, "phs_descriptor")
})

test_that("phs_action stores all properties", {
  action <- phs_action(
    api_call = list(method = "POST", endpoint = "/test"),
    on_success = list(type = "toast", message = "Done!"),
    on_error = "inline",
    navigate = "/products/{id}"
  )
  expect_equal(action$api_call$method, "POST")
  expect_equal(action$api_call$endpoint, "/test")
  expect_equal(action$on_success$message, "Done!")
  expect_equal(action$on_error, "inline")
  expect_equal(action$navigate, "/products/{id}")
})

test_that("phs_action rejects invalid api_call", {
  expect_error(
    phs_action(api_call = list(method = "POST")),
    "api_call"
  )
  expect_error(
    phs_action(api_call = list(endpoint = "/test")),
    "api_call"
  )
})
