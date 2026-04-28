# test-phs_form_rules.R
# Tests for form validation rules and rule execution

# ==============================================================================
# Rule constructors
# ==============================================================================

test_that("required creates correct rule", {
  rule <- required()
  expect_s3_class(rule, "phs_form_rule")
  expect_equal(rule$type, "required")
  expect_equal(rule$message, "This field is required")
  expect_null(rule$when)
})

test_that("required accepts custom message", {
  rule <- required(message = "Name is required")
  expect_equal(rule$message, "Name is required")
})

test_that("required accepts when function", {
  when_fn <- function(all_values) all_values$type == "external"
  rule <- required(when = when_fn)
  expect_identical(rule$when, when_fn)
})

test_that("required rejects non-function when", {
  expect_error(required(when = "bad"), "when")
})

test_that("max_length creates correct rule", {
  rule <- max_length(200)
  expect_s3_class(rule, "phs_form_rule")
  expect_equal(rule$type, "max_length")
  expect_equal(rule$value, 200L)
  expect_equal(rule$message, "Must be at most 200 characters")
})

test_that("min_length creates correct rule", {
  rule <- min_length(5)
  expect_equal(rule$type, "min_length")
  expect_equal(rule$value, 5L)
})

test_that("pattern creates correct rule", {
  rule <- pattern("^[A-Z]")
  expect_equal(rule$type, "pattern")
  expect_equal(rule$value, "^[A-Z]")
})

test_that("email creates correct rule", {
  rule <- email()
  expect_equal(rule$type, "email")
})

test_that("url_rule creates correct rule", {
  rule <- url_rule()
  expect_equal(rule$type, "url")
})

test_that("min_value creates correct rule", {
  rule <- min_value(0)
  expect_equal(rule$type, "min")
  expect_equal(rule$value, 0)
})

test_that("max_value creates correct rule", {
  rule <- max_value(100)
  expect_equal(rule$type, "max")
  expect_equal(rule$value, 100)
})

test_that("custom creates correct rule", {
  fn <- function(value, all_values) NULL
  rule <- custom(fn)
  expect_equal(rule$type, "custom")
  expect_identical(rule$func, fn)
})

test_that("custom rejects non-function", {
  expect_error(custom("not a function"), "func")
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
  rules <- list(required())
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
  rules <- list(max_length(5))
  expect_null(validate_single_field("f1", "hi", rules, list()))
  expect_null(validate_single_field("f1", "hello", rules, list()))
  expect_type(validate_single_field("f1", "toolong", rules, list()), "character")
})

test_that("validate_single_field checks min_length", {
  rules <- list(min_length(3))
  expect_null(validate_single_field("f1", "abc", rules, list()))
  expect_type(validate_single_field("f1", "ab", rules, list()), "character")
})

test_that("validate_single_field checks pattern", {
  rules <- list(pattern("^[A-Z]"))
  expect_null(validate_single_field("f1", "Hello", rules, list()))
  expect_type(validate_single_field("f1", "hello", rules, list()), "character")
})

test_that("validate_single_field checks email", {
  rules <- list(email())
  expect_null(validate_single_field("f1", "test@example.com", rules, list()))
  expect_type(validate_single_field("f1", "not-an-email", rules, list()), "character")
})

test_that("validate_single_field checks url", {
  rules <- list(url_rule())
  expect_null(validate_single_field("f1", "https://example.com", rules, list()))
  expect_type(validate_single_field("f1", "not-a-url", rules, list()), "character")
})

test_that("validate_single_field checks min_value", {
  rules <- list(min_value(10))
  expect_null(validate_single_field("f1", 15, rules, list()))
  expect_type(validate_single_field("f1", 5, rules, list()), "character")
})

test_that("validate_single_field checks max_value", {
  rules <- list(max_value(100))
  expect_null(validate_single_field("f1", 50, rules, list()))
  expect_type(validate_single_field("f1", 150, rules, list()), "character")
})

test_that("validate_single_field skips non-required on empty", {
  rules <- list(max_length(5), email())
  # Empty values should pass non-required rules
  expect_null(validate_single_field("f1", "", rules, list()))
  expect_null(validate_single_field("f1", NULL, rules, list()))
})

test_that("validate_single_field respects conditional when", {
  rules <- list(required(when = function(all_values) all_values$type == "external"))
  all_vals <- list(type = "external")
  expect_equal(
    validate_single_field("url", "", rules, all_vals),
    "This field is required"
  )

  all_vals2 <- list(type = "internal")
  expect_null(validate_single_field("url", "", rules, all_vals2))
})

test_that("validate_single_field checks custom rule", {
  custom_fn <- function(value, all_values) {
    if (nchar(value) > 0 && !grepl("^[A-Z]", value)) {
      "Must start with uppercase"
    }
  }
  rules <- list(custom(custom_fn))
  expect_null(validate_single_field("f1", "Hello", rules, list()))
  expect_equal(
    validate_single_field("f1", "hello", rules, list()),
    "Must start with uppercase"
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
  rules <- list(required(), max_length(200))
  json <- rules_to_client_json(rules)
  expect_type(json, "character")
  parsed <- jsonlite::fromJSON(json)
  expect_equal(nrow(parsed), 2)
  expect_equal(parsed$type, c("required", "max_length"))
})

test_that("rules_to_client_json excludes custom rules", {
  rules <- list(required(), custom(function(v, a) NULL))
  json <- rules_to_client_json(rules)
  parsed <- jsonlite::fromJSON(json)
  expect_equal(nrow(parsed), 1)
  expect_equal(parsed$type, "required")
})

test_that("rules_to_client_json excludes when-conditional rules", {
  rules <- list(
    required(when = function(all_values) TRUE),
    max_length(100)
  )
  json <- rules_to_client_json(rules)
  parsed <- jsonlite::fromJSON(json)
  expect_equal(nrow(parsed), 1)
  expect_equal(parsed$type, "max_length")
})

test_that("rules_to_client_json returns NULL when all rules are server-only", {
  rules <- list(custom(function(v, a) NULL))
  expect_null(rules_to_client_json(rules))
})


test_that("validate_single_field returns first error only", {
  rules <- list(required(), max_length(3))
  # Empty → required fails first
  expect_equal(
    validate_single_field("f1", "", rules, list()),
    "This field is required"
  )
  # Too long → max_length fails
  expect_type(
    validate_single_field("f1", "toolong", rules, list()),
    "character"
  )
})
