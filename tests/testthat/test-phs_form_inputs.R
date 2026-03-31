# test-phs_form_inputs.R
# Tests for form input descriptor constructors and validation rules

# ==============================================================================
# validate_rules helper
# ==============================================================================

test_that("validate_rules accepts NULL", {
  expect_silent(validate_rules(NULL))
})

test_that("validate_rules accepts valid rules list", {
  rules <- list(required(), max_length(100))
  expect_silent(validate_rules(rules))
})

test_that("validate_rules rejects non-list", {
  expect_error(validate_rules("bad"), "rules")
})

test_that("validate_rules rejects non-rule items", {
  expect_error(validate_rules(list("not a rule")), "validation rule")
  expect_error(validate_rules(list(list(type = "fake"))), "validation rule")
})


# ==============================================================================
# generate_form_id
# ==============================================================================

test_that("generate_form_id converts label to snake_case", {
  expect_equal(generate_form_id("Product Title"), "product_title")
  expect_equal(generate_form_id("Contact Email Address"), "contact_email_address")
})

test_that("generate_form_id strips special characters", {
  expect_equal(generate_form_id("What's your name?"), "whats_your_name")
  expect_equal(generate_form_id("Field (optional)"), "field_optional")
})

test_that("generate_form_id collapses multiple spaces/underscores", {
  expect_equal(generate_form_id("Too   many   spaces"), "too_many_spaces")
})


# ==============================================================================
# phs_text_input
# ==============================================================================

test_that("phs_text_input creates correct S3 class hierarchy", {
  input <- phs_text_input("Name")
  expect_s3_class(input, "phs_text_input")
  expect_s3_class(input, "phs_form_input")
})

test_that("phs_text_input auto-generates id from label", {
  input <- phs_text_input("Product Title")
  expect_equal(input$id, "product_title")
  expect_equal(input$label, "Product Title")
})

test_that("phs_text_input accepts explicit id", {
  input <- phs_text_input("Full Name", id = "custom_id")
  expect_equal(input$id, "custom_id")
  expect_equal(input$label, "Full Name")
})

test_that("phs_text_input stores all properties", {
  input <- phs_text_input(
    "Full Name",
    id = "name",
    placeholder = "Enter name",
    value = "default",
    rules = list(required()),
    help_text = "Your legal name",
    width = "50%"
  )
  expect_equal(input$id, "name")
  expect_equal(input$label, "Full Name")
  expect_equal(input$placeholder, "Enter name")
  expect_equal(input$value, "default")
  expect_length(input$rules, 1)
  expect_equal(input$help_text, "Your legal name")
  expect_equal(input$width, "50%")
  expect_equal(input$input_type, "text")
})

test_that("phs_text_input rejects non-string label", {
  expect_error(phs_text_input(123), "label")
})

test_that("phs_text_input rejects invalid rules", {
  expect_error(phs_text_input("X", rules = "bad"), "rules")
})


# ==============================================================================
# phs_textarea_input
# ==============================================================================

test_that("phs_textarea_input creates correct S3 class", {
  input <- phs_textarea_input("Description")
  expect_s3_class(input, "phs_textarea_input")
  expect_s3_class(input, "phs_form_input")
})

test_that("phs_textarea_input auto-generates id", {
  input <- phs_textarea_input("Full Description")
  expect_equal(input$id, "full_description")
})

test_that("phs_textarea_input stores rows", {
  input <- phs_textarea_input("Description", rows = 10)
  expect_equal(input$rows, 10)
  expect_equal(input$input_type, "textarea")
})


# ==============================================================================
# phs_select_input
# ==============================================================================

test_that("phs_select_input creates correct S3 class", {
  input <- phs_select_input("Type", choices = c("A", "B"))
  expect_s3_class(input, "phs_select_input")
  expect_s3_class(input, "phs_form_input")
})

test_that("phs_select_input auto-generates id", {
  input <- phs_select_input("Product Type", choices = c("A", "B"))
  expect_equal(input$id, "product_type")
})

test_that("phs_select_input stores flat choices", {
  input <- phs_select_input(
    "Type",
    choices = c("Dashboard", "Report"),
    selected = "Report"
  )
  expect_equal(input$choices, c("Dashboard", "Report"))
  expect_equal(input$selected, "Report")
  expect_equal(input$input_type, "select")
  expect_true(input$search)
  expect_equal(input$expand_level, 1L)
})

test_that("phs_select_input stores hierarchical choices", {
  tree <- list(
    "Primary Care" = list("GP", "Pharmacy"),
    "Secondary Care" = list("Cardiology" = "cardiology")
  )
  input <- phs_select_input("Topic", choices = tree, expand_level = 2L)
  expect_identical(input$choices, tree)
  expect_equal(input$expand_level, 2L)
})

test_that("phs_select_input rejects invalid choices type", {
  expect_error(phs_select_input("X", choices = 123), "choices")
})

test_that("phs_select_input stores max_select as integer", {
  input <- phs_select_input("X", choices = c("A", "B", "C"), max_select = 2)
  expect_equal(input$max_select, 2L)
  expect_type(input$max_select, "integer")
})

test_that("phs_select_input rejects max_select less than 1", {
  expect_error(phs_select_input("X", choices = c("A"), max_select = 0), "max_select")
})

test_that("phs_select_input auto-injects live counter help text for max_select", {
  ns <- shiny::NS("test")
  input <- phs_select_input("Topic", choices = c("A", "B"), max_select = 3L)
  html <- as.character(materialise(input, ns = ns)$ui)
  # Initial state: "0 / N selected" (updated dynamically by JS)
  expect_match(html, "0 / 3 selected")
  expect_match(html, "data-max-select=\"3\"")
  # data-max-select-counter signals JS to update the help text
  expect_match(html, "data-max-select-counter")
})

test_that("phs_select_input does not overwrite custom help_text with counter", {
  ns <- shiny::NS("test")
  input <- phs_select_input("Topic", choices = c("A", "B"),
                             max_select = 2L, help_text = "Custom hint")
  html <- as.character(materialise(input, ns = ns)$ui)
  expect_match(html, "Custom hint")
  # No counter injection and no data-max-select-counter when custom text given
  expect_false(grepl("0 / 2 selected", html))
  expect_false(grepl("data-max-select-counter", html))
})

test_that("phs_select_input allows NULL choices for dynamic population", {
  input <- phs_select_input("X", choices = NULL)
  expect_null(input$choices)
})


# ==============================================================================
# phs_checkbox_input
# ==============================================================================

test_that("phs_checkbox_input creates correct S3 class", {
  input <- phs_checkbox_input("I agree")
  expect_s3_class(input, "phs_checkbox_input")
  expect_s3_class(input, "phs_form_input")
})

test_that("phs_checkbox_input auto-generates id", {
  input <- phs_checkbox_input("Publicly accessible")
  expect_equal(input$id, "publicly_accessible")
})

test_that("phs_checkbox_input with choices creates group", {
  input <- phs_checkbox_input("Topics",
    choices = c("A", "B", "C"),
    selected = c("A", "C"),
    inline = TRUE
  )
  expect_equal(input$choices, c("A", "B", "C"))
  expect_equal(input$selected, c("A", "C"))
  expect_true(input$inline)
})

test_that("phs_checkbox_input without choices uses single mode", {
  input <- phs_checkbox_input("I agree", selected = TRUE)
  expect_null(input$choices)
  expect_true(input$selected)
  expect_equal(input$input_type, "checkbox")
})


# ==============================================================================
# phs_date_input
# ==============================================================================

test_that("phs_date_input creates correct S3 class", {
  input <- phs_date_input("Date of Birth")
  expect_s3_class(input, "phs_date_input")
  expect_s3_class(input, "phs_form_input")
})

test_that("phs_date_input auto-generates id", {
  input <- phs_date_input("Start Date")
  expect_equal(input$id, "start_date")
})

test_that("phs_date_input stores min/max as Date objects", {
  input <- phs_date_input("DOB",
    min = "2000-01-01",
    max = "2024-12-31"
  )
  expect_s3_class(input$min, "Date")
  expect_s3_class(input$max, "Date")
  expect_equal(as.character(input$min), "2000-01-01")
  expect_equal(as.character(input$max), "2024-12-31")
  expect_equal(input$input_type, "date")
})


# ==============================================================================
# phs_number_input
# ==============================================================================

test_that("phs_number_input creates correct S3 class", {
  input <- phs_number_input("Age")
  expect_s3_class(input, "phs_number_input")
  expect_s3_class(input, "phs_form_input")
})

test_that("phs_number_input auto-generates id", {
  input <- phs_number_input("Priority Score")
  expect_equal(input$id, "priority_score")
})

test_that("phs_number_input stores min/max/step", {
  input <- phs_number_input("Age",
    value = 25, min = 0, max = 120, step = 1
  )
  expect_equal(input$value, 25)
  expect_equal(input$min, 0)
  expect_equal(input$max, 120)
  expect_equal(input$step, 1)
  expect_equal(input$input_type, "number")
})




# ==============================================================================
# phs_composite_input
# ==============================================================================

test_that("phs_composite_input creates correct S3 class", {
  input <- phs_composite_input("Address",
    phs_text_input("Line 1"),
    phs_text_input("Line 2")
  )
  expect_s3_class(input, "phs_composite_input")
  expect_s3_class(input, "phs_form_input")
})

test_that("phs_composite_input auto-generates id", {
  input <- phs_composite_input("Postal Address",
    phs_text_input("Line 1")
  )
  expect_equal(input$id, "postal_address")
})

test_that("phs_composite_input stores layout options", {
  input <- phs_composite_input("Address",
    phs_text_input("L1"),
    phs_text_input("L2"),
    layout = "columns",
    columns = 2
  )
  expect_equal(input$layout, "columns")
  expect_equal(input$columns, 2)
  expect_length(input$children, 2)
})


# ==============================================================================
# visible_when parameter
# ==============================================================================

test_that("visible_when accepts NULL (default)", {
  input <- phs_text_input("X")
  expect_null(input$visible_when)
})

test_that("visible_when accepts a function", {
  vw <- function(all_values) all_values$type == "other"
  input <- phs_text_input("X", visible_when = vw)
  expect_identical(input$visible_when, vw)
})

test_that("visible_when rejects non-function", {
  expect_error(
    phs_text_input("X", visible_when = "bad"),
    "visible_when"
  )
})
