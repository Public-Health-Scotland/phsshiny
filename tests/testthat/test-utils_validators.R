# Unit tests for input validators (utils_validators.R)

# ==============================================================================
# validate_string() tests
# ==============================================================================

test_that("validate_string() accepts valid strings", {
  expect_equal(validate_string("hello", "arg"), "hello")
  expect_equal(validate_string("with spaces", "arg"), "with spaces")
  expect_equal(validate_string("123", "arg"), "123")
})

test_that("validate_string() rejects NULL by default", {
  expect_error(
    validate_string(NULL, "title"),
    "'title' cannot be NULL"
  )
})

test_that("validate_string() accepts NULL when allowed", {
  expect_null(validate_string(NULL, "title", allow_null = TRUE))
})

test_that("validate_string() rejects non-strings", {
  expect_error(
    validate_string(123, "arg"),
    "must be a character string"
  )
  expect_error(
    validate_string(TRUE, "arg"),
    "must be a character string"
  )
  expect_error(
    validate_string(list(), "arg"),
    "must be a character string"
  )
})

test_that("validate_string() rejects vectors", {
  expect_error(
    validate_string(c("a", "b"), "arg"),
    "must be a single string"
  )
})

test_that("validate_string() rejects empty strings by default", {
  expect_error(
    validate_string("", "title"),
    "'title' cannot be empty"
  )
  expect_error(
    validate_string(NA_character_, "title"),
    "'title' cannot be empty"
  )
})

test_that("validate_string() accepts empty when allowed", {
  expect_equal(validate_string("", "arg", allow_empty = TRUE), "")
})

# ==============================================================================
# validate_logical() tests
# ==============================================================================

test_that("validate_logical() accepts TRUE and FALSE", {
  expect_true(validate_logical(TRUE, "flag"))
  expect_false(validate_logical(FALSE, "flag"))
})

test_that("validate_logical() rejects NULL by default", {
  expect_error(
    validate_logical(NULL, "flag"),
    "'flag' cannot be NULL"
  )
})

test_that("validate_logical() accepts NULL when allowed", {
  expect_null(validate_logical(NULL, "flag", allow_null = TRUE))
})

test_that("validate_logical() rejects non-logical values", {
  expect_error(
    validate_logical(1, "flag"),
    "must be TRUE or FALSE"
  )
  expect_error(
    validate_logical("true", "flag"),
    "must be TRUE or FALSE"
  )
})

test_that("validate_logical() rejects vectors", {
  expect_error(
    validate_logical(c(TRUE, FALSE), "flag"),
    "must be a single logical value"
  )
})

test_that("validate_logical() rejects NA", {
  expect_error(
    validate_logical(NA, "flag"),
    "'flag' cannot be NA"
  )
})

# ==============================================================================
# validate_numeric() tests
# ==============================================================================

test_that("validate_numeric() accepts valid numbers", {
  expect_equal(validate_numeric(42, "count"), 42)
  expect_equal(validate_numeric(-5, "offset"), -5)
  expect_equal(validate_numeric(3.14, "ratio"), 3.14)
})

test_that("validate_numeric() enforces minimum", {
  expect_equal(validate_numeric(10, "value", min = 0), 10)
  expect_error(
    validate_numeric(-1, "value", min = 0),
    "must be >= 0"
  )
})

test_that("validate_numeric() enforces maximum", {
  expect_equal(validate_numeric(50, "value", max = 100), 50)
  expect_error(
    validate_numeric(150, "value", max = 100),
    "must be <= 100"
  )
})

test_that("validate_numeric() enforces range", {
  expect_equal(validate_numeric(50, "value", min = 0, max = 100), 50)
  expect_error(validate_numeric(-1, "value", min = 0, max = 100), "must be >= 0")
  expect_error(validate_numeric(101, "value", min = 0, max = 100), "must be <= 100")
})

test_that("validate_numeric() rejects non-numeric", {
  expect_error(
    validate_numeric("42", "count"),
    "must be numeric"
  )
})

test_that("validate_numeric() handles NULL", {
  expect_error(validate_numeric(NULL, "count"), "cannot be NULL")
  expect_null(validate_numeric(NULL, "count", allow_null = TRUE))
})

test_that("validate_numeric() handles NA", {
  expect_error(validate_numeric(NA_real_, "count"), "cannot be NA")
  expect_true(is.na(validate_numeric(NA_real_, "count", allow_na = TRUE)))
})

# ==============================================================================
# validate_list() tests
# ==============================================================================

test_that("validate_list() accepts valid lists", {
  expect_equal(validate_list(list(a = 1), "config"), list(a = 1))
  expect_equal(validate_list(list(), "config"), list())
})

test_that("validate_list() checks required names", {
  expect_equal(
    validate_list(list(name = "test", value = 1), "config", required_names = c("name")),
    list(name = "test", value = 1)
  )
  expect_error(
    validate_list(list(name = "test"), "config", required_names = c("name", "value")),
    "missing required elements: value"
  )
})

test_that("validate_list() rejects non-lists", {
  expect_error(
    validate_list("not a list", "config"),
    "must be a list"
  )
  expect_error(
    validate_list(c(1, 2, 3), "config"),
    "must be a list"
  )
})

test_that("validate_list() handles NULL", {
  expect_error(validate_list(NULL, "config"), "cannot be NULL")
  expect_null(validate_list(NULL, "config", allow_null = TRUE))
})

# ==============================================================================
# validate_choice() tests
# ==============================================================================

test_that("validate_choice() accepts valid choices", {
  expect_equal(validate_choice("a", "opt", c("a", "b", "c")), "a")
  expect_equal(validate_choice("b", "opt", c("a", "b", "c")), "b")
})

test_that("validate_choice() rejects invalid choices", {
  expect_error(
    validate_choice("d", "opt", c("a", "b", "c")),
    "must be one of: 'a', 'b', 'c'. Got: 'd'"
  )
})

test_that("validate_choice() handles NULL", {
  expect_error(validate_choice(NULL, "opt", c("a", "b")), "cannot be NULL")
  expect_null(validate_choice(NULL, "opt", c("a", "b"), allow_null = TRUE))
})

test_that("validate_choice() rejects vectors", {
  expect_error(
    validate_choice(c("a", "b"), "opt", c("a", "b", "c")),
    "must be a single value"
  )
})

# ==============================================================================
# validate_data_frame() tests
# ==============================================================================

test_that("validate_data_frame() accepts valid data frames", {
  df <- data.frame(x = 1:3, y = letters[1:3])
  expect_equal(validate_data_frame(df, "data"), df)
})

test_that("validate_data_frame() checks required columns", {
  df <- data.frame(x = 1:3, y = letters[1:3])
  expect_equal(
    validate_data_frame(df, "data", required_cols = c("x", "y")),
    df
  )
  expect_error(
    validate_data_frame(df, "data", required_cols = c("x", "z")),
    "missing required columns: z"
  )
})

test_that("validate_data_frame() checks minimum rows", {
  df <- data.frame(x = 1:3)
  expect_equal(validate_data_frame(df, "data", min_rows = 2), df)
  expect_error(
    validate_data_frame(df, "data", min_rows = 5),
    "must have at least 5 rows, got 3"
  )
})

test_that("validate_data_frame() rejects non-data frames", {
  expect_error(
    validate_data_frame(list(x = 1:3), "data"),
    "must be a data frame"
  )
  expect_error(
    validate_data_frame(matrix(1:4, 2, 2), "data"),
    "must be a data frame"
  )
})

test_that("validate_data_frame() handles NULL", {
  expect_error(validate_data_frame(NULL, "data"), "cannot be NULL")
  expect_null(validate_data_frame(NULL, "data", allow_null = TRUE))
})

# ==============================================================================
# validate_file_path() tests
# ==============================================================================

test_that("validate_file_path() accepts existing files", {
  temp_file <- tempfile(fileext = ".txt")
  writeLines("test", temp_file)

  expect_equal(validate_file_path(temp_file, "path"), temp_file)

  unlink(temp_file)
})

test_that("validate_file_path() rejects non-existent files by default", {
  expect_error(
    validate_file_path("/nonexistent/path.txt", "path"),
    "File not found"
  )
})

test_that("validate_file_path() allows non-existent when must_exist is FALSE", {
  expect_equal(
    validate_file_path("/nonexistent/path.txt", "path", must_exist = FALSE),
    "/nonexistent/path.txt"
  )
})

test_that("validate_file_path() checks extensions", {
  temp_yaml <- tempfile(fileext = ".yml")
  writeLines("test: value", temp_yaml)

  expect_equal(
    validate_file_path(temp_yaml, "path", extensions = c("yml", "yaml")),
    temp_yaml
  )

  expect_error(
    validate_file_path(temp_yaml, "path", extensions = c("json")),
    "must have extension '.json'"
  )

  unlink(temp_yaml)
})

test_that("validate_file_path() handles NULL", {
  expect_error(validate_file_path(NULL, "path"), "cannot be NULL")
  expect_null(validate_file_path(NULL, "path", allow_null = TRUE))
})

# ==============================================================================
# validate_color() tests
# ==============================================================================

test_that("validate_color() accepts hex colours", {
  expect_equal(validate_color("#FF0000", "colour"), "#FF0000")
  expect_equal(validate_color("#abc", "colour"), "#ABC")  # Normalized to uppercase
  expect_equal(validate_color("#aabbcc", "colour"), "#AABBCC")
  expect_equal(validate_color("#aabbccdd", "colour"), "#AABBCCDD")  # With alpha
})

test_that("validate_color() accepts named colours", {
  expect_equal(validate_color("red", "colour"), "red")
  expect_equal(validate_color("blue", "colour"), "blue")
  expect_equal(validate_color("darkgreen", "colour"), "darkgreen")
})

test_that("validate_color() rejects invalid colours", {
  expect_error(
    validate_color("not-a-color", "colour"),
    "must be a valid colour"
  )
  expect_error(
    validate_color("#GGG", "colour"),
    "must be a valid colour"
  )
  expect_error(
    validate_color("#12345", "colour"),  # Wrong length
    "must be a valid colour"
  )
})

test_that("validate_color() can reject named colours", {
  expect_error(
    validate_color("red", "colour", allow_named = FALSE),
    "must be a valid colour"
  )
})

test_that("validate_color() handles NULL", {
  expect_error(validate_color(NULL, "colour"), "cannot be NULL")
  expect_null(validate_color(NULL, "colour", allow_null = TRUE))
})

# ==============================================================================
# validate_date() tests
# ==============================================================================

test_that("validate_date() accepts Date objects", {
  d <- as.Date("2024-01-15")
  expect_equal(validate_date(d, "date"), d)
})

test_that("validate_date() converts valid date strings", {
  expect_equal(
    validate_date("2024-01-15", "date"),
    as.Date("2024-01-15")
  )
  expect_equal(
    validate_date("15/01/2024", "date"),
    as.Date("2024-01-15")
  )
})

test_that("validate_date() rejects invalid date strings", {
  expect_error(
    validate_date("not-a-date", "date"),
    "could not be parsed as a date"
  )
  expect_error(
    validate_date("2024/13/45", "date"),
    "could not be parsed as a date"
  )
})

test_that("validate_date() handles NULL", {
  expect_error(validate_date(NULL, "date"), "cannot be NULL")
  expect_null(validate_date(NULL, "date", allow_null = TRUE))
})

test_that("validate_date() rejects vectors", {
  expect_error(
    validate_date(c("2024-01-01", "2024-01-02"), "date"),
    "must be a single date value"
  )
})

# ==============================================================================
# validate_function() tests
# ==============================================================================

test_that("validate_function() accepts functions", {
  f <- function(x) x + 1
  expect_equal(validate_function(f, "fn"), f)
  expect_equal(validate_function(sum, "fn"), sum)
})

test_that("validate_function() rejects non-functions", {
  expect_error(
    validate_function("not a function", "fn"),
    "must be a function"
  )
  expect_error(
    validate_function(123, "fn"),
    "must be a function"
  )
})

test_that("validate_function() handles NULL", {
  expect_error(validate_function(NULL, "fn"), "cannot be NULL")
  expect_null(validate_function(NULL, "fn", allow_null = TRUE))
})

# ==============================================================================
# assert_that() tests
# ==============================================================================

test_that("assert_that() passes for TRUE condition", {
  expect_silent(assert_that(TRUE, "This should not error"))
  expect_invisible(assert_that(1 == 1, "This should not error"))
})

test_that("assert_that() errors for FALSE condition", {
  expect_error(
    assert_that(FALSE, "Custom error message"),
    "Custom error message"
  )
  expect_error(
    assert_that(1 == 2, "Numbers don't match"),
    "Numbers don't match"
  )
})

test_that("assert_that() errors for non-TRUE values", {
  expect_error(
    assert_that(NA, "NA is not TRUE"),
    "NA is not TRUE"
  )
})


# ==============================================================================
# validate_rules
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
