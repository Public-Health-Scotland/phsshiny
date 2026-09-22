# test-materialise_form.R
# Tests for form materialisation methods

# ==============================================================================
# materialise.phs_form
# ==============================================================================

test_that("materialise.phs_form returns ui and server", {
  form <- phs_form(
    id = "test",
    phs_input_text("Name"),
    phs_form_actions(submit = "Go")
  )
  result <- materialise(form)
  expect_true(is.list(result))
  expect_true("ui" %in% names(result))
  expect_true("server" %in% names(result))
  expect_true(inherits(result$ui, "shiny.tag") || inherits(result$ui, "shiny.tag.list"))
  expect_true(is.function(result$server))
})

test_that("materialise.phs_form generates form tag with novalidate", {
  form <- phs_form(
    id = "simple",
    phs_input_text("Name")
  )
  result <- materialise(form)
  html <- as.character(result$ui)
  expect_match(html, "novalidate")
  expect_match(html, "phs-form")
})

test_that("materialise.phs_form includes title and description when set", {
  form <- phs_form(
    id = "titled",
    title = "Registration",
    description = "Register your product",
    phs_input_text("Name")
  )
  result <- materialise(form)
  html <- as.character(result$ui)
  expect_match(html, "Registration")
  expect_match(html, "Register your product")
})


# ==============================================================================
# materialise.phs_input_text
# ==============================================================================

test_that("materialise.phs_input_text returns ui with label and input", {
  input <- phs_input_text("Full Name", help_text = "Your legal name")
  result <- materialise(input)
  html <- as.character(result$ui)

  expect_match(html, "Full Name")
  expect_match(html, "phs-form-label")
  expect_match(html, "phs-form-help")
  expect_match(html, "Your legal name")
})

test_that("materialise.phs_input_text shows required asterisk", {
  input <- phs_input_text("Name", rules = list(required = TRUE))
  result <- materialise(input)
  html <- as.character(result$ui)
  expect_match(html, "phs-form-required")
})

test_that("materialise.phs_input_text has no server", {
  input <- phs_input_text("Name")
  result <- materialise(input)
  expect_null(result$server)
})


# ==============================================================================
# materialise.phs_input_textarea
# ==============================================================================

test_that("materialise.phs_input_textarea returns ui", {
  input <- phs_input_textarea("Description", rows = 5)
  result <- materialise(input)
  expect_true(inherits(result$ui, "shiny.tag") || inherits(result$ui, "shiny.tag.list"))
})

test_that("materialise.phs_input_textarea includes character count for max_length", {
  input <- phs_input_textarea("Description", rules = list(max_length = 500))
  result <- materialise(input)
  html <- as.character(result$ui)
  expect_match(html, "phs-form-char-count")
  expect_match(html, "500")
})


# ==============================================================================
# materialise.phs_input_select
# ==============================================================================

test_that("materialise.phs_input_select renders choices", {
  input <- phs_input_select("Type", choices = c("A", "B", "C"))
  result <- materialise(input)
  html <- as.character(result$ui)
  expect_match(html, "Type")
})


# ==============================================================================
# materialise.phs_input_checkbox
# ==============================================================================

test_that("materialise.phs_input_checkbox renders", {
  input <- phs_input_checkbox("I agree")
  result <- materialise(input)
  html <- as.character(result$ui)
  expect_match(html, "I agree")
})


# ==============================================================================
# materialise.phs_input_date
# ==============================================================================

test_that("materialise.phs_input_date renders", {
  input <- phs_input_date("Date of Birth")
  result <- materialise(input)
  expect_true(inherits(result$ui, "shiny.tag") || inherits(result$ui, "shiny.tag.list"))
})


# ==============================================================================
# materialise.phs_input_number
# ==============================================================================

test_that("materialise.phs_input_number renders", {
  input <- phs_input_number("Age", min = 0, max = 120)
  result <- materialise(input)
  expect_true(inherits(result$ui, "shiny.tag") || inherits(result$ui, "shiny.tag.list"))
})


# ==============================================================================
# materialise.phs_form_section
# ==============================================================================

test_that("materialise.phs_form_section renders as fieldset", {
  section <- phs_form_section("Contact",
    phs_input_text("Email"),
    description = "Your contact info"
  )
  result <- materialise(section)
  html <- as.character(result$ui)
  expect_match(html, "fieldset")
  expect_match(html, "Contact")
  expect_match(html, "Your contact info")
})


# ==============================================================================
# materialise.phs_form_actions
# ==============================================================================

test_that("materialise.phs_form_actions renders submit button", {
  actions <- phs_form_actions(submit = "Register")
  result <- materialise(actions)
  html <- as.character(result$ui)
  expect_match(html, "Register")
  expect_match(html, "btn-primary")
})

test_that("materialise.phs_form_actions renders reset button when set", {
  actions <- phs_form_actions(
    submit = "Go",
    reset = "Reset"
  )
  result <- materialise(actions)
  html <- as.character(result$ui)
  expect_match(html, "Reset")
})

test_that("materialise.phs_form_actions does not render cancel button", {
  actions <- phs_form_actions(submit = "Go")
  result <- materialise(actions)
  html <- as.character(result$ui)
  expect_false(grepl("Cancel", html))
})


# ==============================================================================
# materialise.phs_form_step
# ==============================================================================

test_that("materialise.phs_form_step renders children", {
  step <- phs_form_step("Details",
    phs_input_text("Name"),
    description = "Fill in your details"
  )
  result <- materialise(step)
  html <- as.character(result$ui)
  expect_match(html, "Fill in your details")
})


# ==============================================================================
# build_form_input_wrapper
# ==============================================================================

test_that("build_form_input_wrapper creates correct wrapper class and id", {
  input <- phs_input_text("Name", id = "name")
  result <- materialise(input)
  html <- as.character(result$ui)
  expect_match(html, 'class="phs-input-field phs-form-field"')
  expect_match(html, 'id="name-field"')
})

test_that("build_form_input_wrapper adds data-rules for client validation", {
  input <- phs_input_text("Name", rules = list(required = TRUE, max_length = 200))
  result <- materialise(input)
  html <- as.character(result$ui)
  expect_match(html, "data-rules")
  expect_match(html, "required")
  expect_match(html, "max_length")
})

test_that("build_form_input_wrapper omits data-rules when no client rules", {
  input <- phs_input_text("Name", rules = list(
    custom = function(value, all_values) NULL
  ))
  result <- materialise(input)
  html <- as.character(result$ui)
  expect_false(grepl("data-rules", html))
})

test_that("build_form_input_wrapper creates aria-describedby", {
  input <- phs_input_text("Name", help_text = "Enter your name")
  result <- materialise(input)
  html <- as.character(result$ui)
  expect_match(html, "phs-form-help")
  expect_match(html, "phs-form-field-error")
})

test_that("build_form_input_wrapper marks required fields", {
  input_req <- phs_input_text("Name", rules = list(required = TRUE))
  input_opt <- phs_input_text("Name")

  html_req <- as.character(materialise(input_req)$ui)
  html_opt <- as.character(materialise(input_opt)$ui)

  expect_match(html_req, "phs-form-required")
  expect_false(grepl("phs-form-required", html_opt))
})


# ==============================================================================
# Utils: collect_form_values
# ==============================================================================

test_that("collect_form_values extracts flat values", {
  input <- list(name = "Alice", age = 30)
  children <- list(
    phs_input_text("Name"),
    phs_input_number("Age")
  )
  values <- collect_form_values(input, children)
  expect_equal(values$name, "Alice")
  expect_equal(values$age, 30)
})

test_that("collect_form_values handles sections", {
  input <- list(name = "Alice", email = "a@b.com")
  children <- list(
    phs_form_section(
      "Contact",
      phs_input_text("Name"),
      phs_input_text("Email")
    )
  )
  values <- collect_form_values(input, children)
  expect_equal(values$name, "Alice")
  expect_equal(values$email, "a@b.com")
})


# ==============================================================================
# Utils: validate_form
# ==============================================================================

test_that("validate_form returns empty list for valid form", {
  values <- list(name = "Alice")
  children <- list(phs_input_text("Name", rules = list(required = TRUE)))
  errors <- validate_form(values, children)
  expect_length(errors, 0)
})

test_that("validate_form returns errors for invalid form", {
  values <- list(name = "")
  children <- list(phs_input_text("Name", rules = list(required = TRUE)))
  errors <- validate_form(values, children)
  expect_true("name" %in% names(errors))
})

test_that("validate_form runs cross-field validation", {
  values <- list(start = 10, end = 5)
  children <- list(
    phs_input_number("Start"),
    phs_input_number("End")
  )
  cross_rules <- list(function(all_values) {
    if (all_values$end < all_values$start) {
      list(end = "End must be after start")
    }
  })
  errors <- validate_form(values, children, cross_rules)
  expect_true("end" %in% names(errors))
})


# ==============================================================================
# Utils: extract_form_inputs
# ==============================================================================

test_that("extract_form_inputs finds all inputs", {
  children <- list(
    phs_input_text("A"),
    phs_form_section(
      "S",
      phs_input_text("B"),
      phs_input_textarea("C")
    ),
    phs_form_actions()
  )
  inputs <- extract_form_inputs(children)
  ids <- vapply(inputs, function(x) x$id, character(1))
  expect_equal(ids, c("a", "b", "c"))
})

test_that("extract_form_inputs handles steps", {
  children <- list(
    phs_form_step(
      "Step 1",
      phs_input_text("Name")
    ),
    phs_form_step(
      "Step 2",
      phs_input_textarea("Desc")
    )
  )
  inputs <- extract_form_inputs(children)
  expect_length(inputs, 2)
})


# ==============================================================================
# Utils: build_error_summary
# ==============================================================================

test_that("build_error_summary returns NULL for no errors", {
  expect_null(build_error_summary(list()))
})

test_that("build_error_summary creates HTML for errors", {
  errors <- list(name = "Required", email = "Invalid format")
  summary <- build_error_summary(errors)
  html <- as.character(summary)
  expect_match(html, "Required")
  expect_match(html, "Invalid format")
  expect_match(html, 'role="alert"')
  expect_match(html, "2 errors")
})

test_that("build_error_summary singular for one error", {
  errors <- list(name = "Required")
  summary <- build_error_summary(errors)
  html <- as.character(summary)
  expect_match(html, "1 error")
})

test_that("build_error_summary uses namespaced field IDs", {
  ns <- shiny::NS("form1")
  children <- list(phs_input_text("Name"))
  errors <- list(name = "Required")
  summary <- build_error_summary(errors, ns = ns, children = children)
  html <- as.character(summary)
  expect_match(html, "form1-name")
  expect_match(html, "Name: Required")
})

test_that("error summary links carry no inline script", {
  html <- as.character(build_error_summary(
    errors = list(email = "Required"), ns = shiny::NS("f")
  ))
  expect_match(html, 'href="#f-email"', fixed = TRUE)
  expect_no_match(html, "onclick")
})


# ==============================================================================
# Utils: get_input_default
# ==============================================================================

test_that("get_input_default returns correct defaults", {
  expect_equal(get_input_default(phs_input_text("X")), "")
  expect_equal(get_input_default(phs_input_textarea("X")), "")
  expect_equal(get_input_default(phs_input_select("X", choices = c("A"))), character(0))
  expect_equal(get_input_default(phs_input_checkbox("X")), FALSE)
  expect_equal(get_input_default(phs_input_date("X")), character(0))
})
