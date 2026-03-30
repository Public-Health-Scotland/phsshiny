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

test_that("phs_select_input stores choices and multiple", {
  input <- phs_select_input(
    "Type",
    choices = c("Dashboard", "Report"),
    selected = "Report",
    multiple = TRUE
  )
  expect_equal(input$choices, c("Dashboard", "Report"))
  expect_equal(input$selected, "Report")
  expect_true(input$multiple)
  expect_equal(input$input_type, "select")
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
# phs_tree_select
# ==============================================================================

test_that("phs_tree_select creates correct S3 class", {
  tree <- list("Scotland" = list(
    "NHS Lothian" = "lothian",
    "NHS GGC" = "ggc"
  ))
  input <- phs_tree_select("Health Board", tree = tree)
  expect_s3_class(input, "phs_tree_select")
  expect_s3_class(input, "phs_form_input")
})

test_that("phs_tree_select auto-generates id", {
  tree <- list("A" = list("B" = "b"))
  input <- phs_tree_select("Health Board", tree = tree)
  expect_equal(input$id, "health_board")
})

test_that("phs_tree_select stores tree and options", {
  tree <- list("A" = list("B" = "b", "C" = "c"))
  input <- phs_tree_select("X",
    tree = tree,
    selected = c("b"),
    search = TRUE,
    expand_level = 2
  )
  expect_identical(input$tree, tree)
  expect_equal(input$selected, c("b"))
  expect_true(input$search)
  expect_equal(input$expand_level, 2)
  expect_equal(input$input_type, "tree_select")
})

test_that("phs_tree_select rejects non-list tree", {
  expect_error(phs_tree_select("X", tree = "bad"), "tree")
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
