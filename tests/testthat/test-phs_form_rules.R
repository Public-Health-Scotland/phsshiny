# test-phs_form_rules.R
# Tests for the declarative rules list, rule building, and rule execution

# ==============================================================================
# build_rules: short form
# ==============================================================================

test_that("build_rules returns NULL for no rules", {
  expect_null(build_rules(NULL))
  expect_null(build_rules(list()))
})

test_that("build_rules builds required from TRUE", {
  rules <- build_rules(list(required = TRUE))
  expect_length(rules, 1)
  expect_s3_class(rules[[1]], "phs_form_rule")
  expect_equal(rules[[1]]$type, "required")
  expect_equal(rules[[1]]$message, "This field is required")
  expect_null(rules[[1]]$when)
})

test_that("build_rules drops a rule set to FALSE", {
  expect_null(build_rules(list(required = FALSE)))

  rules <- build_rules(list(required = FALSE, min_length = 3))
  expect_length(rules, 1)
  expect_equal(rules[[1]]$type, "min_length")
})

test_that("build_rules builds length rules with default messages", {
  rules <- build_rules(list(min_length = 3, max_length = 200))
  expect_equal(rules[[1]]$type, "min_length")
  expect_equal(rules[[1]]$value, 3L)
  expect_equal(rules[[2]]$value, 200L)
  expect_equal(rules[[2]]$message, "Must be at most 200 characters")
})

test_that("build_rules builds pattern and the on-or-off format rules", {
  rules <- build_rules(list(pattern = "^[A-Z]", email = TRUE, url = TRUE))
  expect_equal(rules[[1]]$value, "^[A-Z]")
  expect_equal(rules[[1]]$message, "Invalid format")
  expect_equal(rules[[2]]$type, "email")
  expect_equal(rules[[3]]$type, "url")
})

test_that("build_rules builds value bounds under their public names", {
  rules <- build_rules(list(min_value = 0, max_value = 120))
  expect_equal(rules[[1]]$type, "min_value")
  expect_equal(rules[[1]]$value, 0)
  expect_equal(rules[[2]]$type, "max_value")
  expect_equal(rules[[2]]$value, 120)
})

test_that("build_rules builds a custom rule from a bare function", {
  fn <- function(value, all_values) NULL
  rules <- build_rules(list(custom = fn))
  expect_equal(rules[[1]]$type, "custom")
  expect_identical(rules[[1]]$func, fn)
  expect_null(rules[[1]]$value)
})

test_that("build_rules preserves the order written", {
  rules <- build_rules(list(required = TRUE, min_length = 3, email = TRUE))
  expect_equal(
    vapply(rules, function(r) r$type, character(1)),
    c("required", "min_length", "email")
  )
})


# ==============================================================================
# build_rules: long form
# ==============================================================================

test_that("build_rules accepts a custom message", {
  rules <- build_rules(list(required = list(message = "Enter a postcode")))
  expect_equal(rules[[1]]$message, "Enter a postcode")
})

test_that("build_rules accepts value and message together", {
  rules <- build_rules(list(
    pattern = list(value = "^[A-Z]{1,2}[0-9]", message = "Not a postcode")
  ))
  expect_equal(rules[[1]]$value, "^[A-Z]{1,2}[0-9]")
  expect_equal(rules[[1]]$message, "Not a postcode")
})

test_that("build_rules accepts when on any rule, not just required", {
  when_fn <- function(all_values) all_values$type == "external"

  required_rule <- build_rules(list(required = list(when = when_fn)))
  expect_identical(required_rule[[1]]$when, when_fn)

  min_rule <- build_rules(list(min_value = list(value = 0, when = when_fn)))
  expect_identical(min_rule[[1]]$when, when_fn)

  email_rule <- build_rules(list(email = list(when = when_fn)))
  expect_identical(email_rule[[1]]$when, when_fn)
})

test_that("build_rules mixes short and long forms in one list", {
  rules <- build_rules(list(
    required   = TRUE,
    min_length = list(value = 3, message = "Too short"),
    email      = TRUE
  ))
  expect_length(rules, 3)
  expect_equal(rules[[2]]$message, "Too short")
})


# ==============================================================================
# build_rules: errors
# ==============================================================================

test_that("build_rules rejects a non-list", {
  expect_error(build_rules("bad"), "named list")
})

test_that("build_rules rejects unnamed entries", {
  expect_error(build_rules(list(TRUE)), "must be named")
  expect_error(build_rules(list(required = TRUE, 3)), "must be named")
})

test_that("build_rules rejects an unknown rule name and lists the valid set", {
  err <- tryCatch(
    build_rules(list(min_lenght = 3)),
    error = function(e) conditionMessage(e)
  )
  expect_match(err, "min_lenght")
  expect_match(err, "min_length")
})

test_that("build_rules rejects an unknown setting in the long form", {
  expect_error(
    build_rules(list(min_length = list(value = 3, msg = "x"))),
    "msg"
  )
})

test_that("build_rules requires a value for rules that need one", {
  expect_error(build_rules(list(min_length = list(message = "x"))), "needs a value")
  expect_error(build_rules(list(pattern = list(message = "x"))), "needs a value")
})

test_that("build_rules rejects a value on an on-or-off rule", {
  expect_error(build_rules(list(required = "yes")), "on or off")
})

test_that("build_rules rejects a non-function when", {
  expect_error(build_rules(list(required = list(when = "bad"))), "must be a function")
})

test_that("build_rules rejects a non-function custom rule", {
  expect_error(build_rules(list(custom = "not a function")), "function")
})

test_that("build_rules validates rule values", {
  expect_error(build_rules(list(min_length = "three")))
  expect_error(build_rules(list(pattern = 42)))
})


# ==============================================================================
# Rules reach the inputs that declare them
# ==============================================================================

test_that("input constructors normalise their rules list", {
  input <- phs_input_text("Name", rules = list(required = TRUE, max_length = 100))
  expect_length(input$rules, 2)
  expect_s3_class(input$rules[[1]], "phs_form_rule")
  expect_equal(input$rules[[2]]$value, 100L)
})

test_that("input constructors report a bad rule when the descriptor is written", {
  expect_error(phs_input_text("Name", rules = list(nonsense = TRUE)), "nonsense")
})

test_that("composite inputs normalise their rules list", {
  input <- phs_composite_input(
    "Address",
    phs_input_text("Line 1"),
    rules = list(required = TRUE)
  )
  expect_s3_class(input$rules[[1]], "phs_form_rule")
})


# ==============================================================================
# is_empty_value
# ==============================================================================

test_that("is_empty_value detects NULL", {
  expect_true(is_empty_value(NULL))
})

test_that("is_empty_value detects empty string", {
  expect_true(is_empty_value(""))
  expect_true(is_empty_value("  "))
})

test_that("is_empty_value detects NA", {
  expect_true(is_empty_value(NA_character_))
  expect_true(is_empty_value(NA))
})

test_that("is_empty_value returns FALSE for valid values", {
  expect_false(is_empty_value("hello"))
  expect_false(is_empty_value(42))
  expect_false(is_empty_value(TRUE))
  expect_false(is_empty_value(0))
})

test_that("is_empty_value handles zero-length character", {
  expect_true(is_empty_value(character(0)))
})


# ==============================================================================
# validate_single_field
# ==============================================================================

test_that("validate_single_field returns NULL for no rules", {
  expect_null(validate_single_field("f1", "value", NULL, list()))
  expect_null(validate_single_field("f1", "value", list(), list()))
})

test_that("validate_single_field checks required", {
  rules <- build_rules(list(required = TRUE))
  expect_null(validate_single_field("f1", "hello", rules, list()))
  expect_equal(
    validate_single_field("f1", "", rules, list()),
    "This field is required"
  )
  expect_equal(
    validate_single_field("f1", NULL, rules, list()),
    "This field is required"
  )
})

test_that("validate_single_field checks max_length", {
  rules <- build_rules(list(max_length = 5))
  expect_null(validate_single_field("f1", "hi", rules, list()))
  expect_null(validate_single_field("f1", "hello", rules, list()))
  expect_type(validate_single_field("f1", "toolong", rules, list()), "character")
})

test_that("validate_single_field checks min_length", {
  rules <- build_rules(list(min_length = 3))
  expect_null(validate_single_field("f1", "abc", rules, list()))
  expect_type(validate_single_field("f1", "ab", rules, list()), "character")
})

test_that("validate_single_field checks pattern", {
  rules <- build_rules(list(pattern = "^[A-Z]"))
  expect_null(validate_single_field("f1", "Hello", rules, list()))
  expect_type(validate_single_field("f1", "hello", rules, list()), "character")
})

test_that("validate_single_field checks email", {
  rules <- build_rules(list(email = TRUE))
  expect_null(validate_single_field("f1", "test@example.com", rules, list()))
  expect_type(validate_single_field("f1", "not-an-email", rules, list()), "character")
})

test_that("validate_single_field checks url", {
  rules <- build_rules(list(url = TRUE))
  expect_null(validate_single_field("f1", "https://example.com", rules, list()))
  expect_type(validate_single_field("f1", "not-a-url", rules, list()), "character")
})

test_that("validate_single_field checks min_value", {
  rules <- build_rules(list(min_value = 10))
  expect_null(validate_single_field("f1", 15, rules, list()))
  expect_type(validate_single_field("f1", 5, rules, list()), "character")
})

test_that("validate_single_field checks max_value", {
  rules <- build_rules(list(max_value = 100))
  expect_null(validate_single_field("f1", 50, rules, list()))
  expect_type(validate_single_field("f1", 150, rules, list()), "character")
})

test_that("validate_single_field skips non-required on empty", {
  rules <- build_rules(list(max_length = 5, email = TRUE))
  expect_null(validate_single_field("f1", "", rules, list()))
  expect_null(validate_single_field("f1", NULL, rules, list()))
})

test_that("validate_single_field respects conditional when", {
  rules <- build_rules(list(
    required = list(when = function(all_values) all_values$type == "external")
  ))
  expect_equal(
    validate_single_field("url", "", rules, list(type = "external")),
    "This field is required"
  )
  expect_null(validate_single_field("url", "", rules, list(type = "internal")))
})

test_that("validate_single_field honours when on a rule other than required", {
  rules <- build_rules(list(
    min_value = list(value = 10, when = function(all_values) all_values$strict)
  ))
  expect_type(
    validate_single_field("n", 5, rules, list(strict = TRUE)),
    "character"
  )
  expect_null(validate_single_field("n", 5, rules, list(strict = FALSE)))
})

test_that("validate_single_field checks custom rule", {
  rules <- build_rules(list(
    custom = function(value, all_values) {
      if (nchar(value) > 0 && !grepl("^[A-Z]", value)) {
        "Must start with uppercase"
      }
    }
  ))
  expect_null(validate_single_field("f1", "Hello", rules, list()))
  expect_equal(
    validate_single_field("f1", "hello", rules, list()),
    "Must start with uppercase"
  )
})

test_that("validate_single_field returns first error only", {
  rules <- build_rules(list(required = TRUE, max_length = 3))
  expect_equal(
    validate_single_field("f1", "", rules, list()),
    "This field is required"
  )
  expect_type(
    validate_single_field("f1", "toolong", rules, list()),
    "character"
  )
})


# ==============================================================================
# rules_to_client_json
# ==============================================================================

test_that("rules_to_client_json returns NULL for no rules", {
  expect_null(rules_to_client_json(NULL))
  expect_null(rules_to_client_json(list()))
})

test_that("rules_to_client_json serialises client-checkable rules", {
  rules <- build_rules(list(required = TRUE, max_length = 200))
  json <- rules_to_client_json(rules)
  expect_type(json, "character")
  parsed <- jsonlite::fromJSON(json)
  expect_equal(nrow(parsed), 2)
  expect_equal(parsed$type, c("required", "max_length"))
})

test_that("rules_to_client_json excludes custom rules", {
  rules <- build_rules(list(required = TRUE, custom = function(v, a) NULL))
  parsed <- jsonlite::fromJSON(rules_to_client_json(rules))
  expect_equal(nrow(parsed), 1)
  expect_equal(parsed$type, "required")
})

test_that("rules_to_client_json excludes when-conditional rules", {
  rules <- build_rules(list(
    required   = list(when = function(all_values) TRUE),
    max_length = 100
  ))
  parsed <- jsonlite::fromJSON(rules_to_client_json(rules))
  expect_equal(nrow(parsed), 1)
  expect_equal(parsed$type, "max_length")
})

test_that("rules_to_client_json returns NULL when all rules are server-only", {
  rules <- build_rules(list(custom = function(v, a) NULL))
  expect_null(rules_to_client_json(rules))
})
