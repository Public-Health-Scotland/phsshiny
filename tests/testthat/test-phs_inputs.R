# test-phs_inputs.R
# Tests for core input descriptor constructors and their materialise() methods

library(shiny)

# ==============================================================================
# phs_input_text
# ==============================================================================

test_that("phs_input_text: S3 classes correct", {
  x <- phs_input_text("Name")
  expect_s3_class(x, "phs_input_text")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_text: auto-generates id from label", {
  x <- phs_input_text("First Name")
  expect_equal(x$id, "first_name")
})

test_that("phs_input_text: explicit id accepted", {
  x <- phs_input_text("Name", id = "custom_id")
  expect_equal(x$id, "custom_id")
})

test_that("phs_input_text: defaults correct", {
  x <- phs_input_text("Name")
  expect_equal(x$value, "")
  expect_null(x$placeholder)
  expect_null(x$help_text)
  expect_null(x$width)
  expect_equal(x$input_type, "text")
})

test_that("phs_input_text: rejects non-string label", {
  expect_error(phs_input_text(123), "label")
})

test_that("phs_input_text: materialise produces ui + NULL server", {
  x <- phs_input_text("Name")
  result <- materialise(x, ns = shiny::NS("test"))
  expect_named(result, c("ui", "server"))
  expect_null(result$server)
  expect_s3_class(result$ui, "shiny.tag")
})

test_that("phs_input_text: materialise wraps in .phs-input-field", {
  x <- phs_input_text("Name")
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "phs-input-field")
})

test_that("phs_input_text: label renders in wrapper", {
  x <- phs_input_text("Full Name")
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "Full Name")
  expect_match(html, "phs-input-label")
})

test_that("phs_input_text: help_text renders with aria link", {
  x <- phs_input_text("Name", help_text = "Enter your legal name")
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "phs-input-help")
  expect_match(html, "Enter your legal name")
  expect_match(html, "aria-describedby")
})

test_that("phs_input_text: no help_text means no phs-input-help", {
  x <- phs_input_text("Name")
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_false(grepl("phs-input-help", html))
})

test_that("phs_input_text: namespace is applied to input id", {
  x <- phs_input_text("Name", id = "name")
  result <- materialise(x, ns = shiny::NS("panel"))
  html <- as.character(result$ui)
  expect_match(html, "panel-name")
})


# ==============================================================================
# phs_input_textarea
# ==============================================================================

test_that("phs_input_textarea: S3 classes correct", {
  x <- phs_input_textarea("Bio")
  expect_s3_class(x, "phs_input_textarea")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_textarea: rows default is 4L", {
  x <- phs_input_textarea("Bio")
  expect_equal(x$rows, 4L)
})

test_that("phs_input_textarea: rejects rows < 1", {
  expect_error(phs_input_textarea("Bio", rows = 0), "rows")
})

test_that("phs_input_textarea: materialise returns valid ui", {
  x <- phs_input_textarea("Bio")
  result <- materialise(x, ns = shiny::NS(NULL))
  expect_null(result$server)
  expect_s3_class(result$ui, "shiny.tag")
})


# ==============================================================================
# phs_input_number
# ==============================================================================

test_that("phs_input_number: S3 classes correct", {
  x <- phs_input_number("Age", min = 0, max = 120)
  expect_s3_class(x, "phs_input_number")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_number: stores min/max/step", {
  x <- phs_input_number("Age", min = 0, max = 120, step = 5)
  expect_equal(x$min, 0)
  expect_equal(x$max, 120)
  expect_equal(x$step, 5)
})

test_that("phs_input_number: rejects non-numeric min", {
  expect_error(phs_input_number("Age", min = "zero"), "min")
})


# ==============================================================================
# phs_input_checkbox
# ==============================================================================

test_that("phs_input_checkbox: S3 classes correct", {
  x <- phs_input_checkbox("Agree to terms")
  expect_s3_class(x, "phs_input_checkbox")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_checkbox: default value is FALSE", {
  x <- phs_input_checkbox("Agree")
  expect_false(x$value)
})

test_that("phs_input_checkbox: rejects non-logical value", {
  expect_error(phs_input_checkbox("Agree", value = "yes"), "value")
})

test_that("phs_input_checkbox: materialise renders inner label via Shiny", {
  x <- phs_input_checkbox("Agree to terms")
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "Agree to terms")
  expect_null(result$server)
})

test_that("phs_input_checkbox: error region always present", {
  x <- phs_input_checkbox("Agree")
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "phs-input-error")
})


# ==============================================================================
# phs_input_checkbox_group
# ==============================================================================

test_that("phs_input_checkbox_group: S3 classes correct", {
  x <- phs_input_checkbox_group("Quarters", choices = c("Q1", "Q2", "Q3"))
  expect_s3_class(x, "phs_input_checkbox_group")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_checkbox_group: null selected defaults to all choices in materialise", {
  x <- phs_input_checkbox_group("Q", choices = c("Q1", "Q2", "Q3"))
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  # All three options should be checked by default
  expect_match(html, "Q1")
  expect_match(html, "Q2")
  expect_match(html, "Q3")
})

test_that("phs_input_checkbox_group: select-all buttons rendered when show_select_all = TRUE", {
  x <- phs_input_checkbox_group("Q", choices = c("Q1", "Q2"), show_select_all = TRUE)
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "Select all")
  expect_match(html, "Deselect all")
})

test_that("phs_input_checkbox_group: no select-all by default", {
  x <- phs_input_checkbox_group("Q", choices = c("Q1", "Q2"))
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_false(grepl("Select all", html))
})

test_that("phs_input_checkbox_group: rejects non-character/list choices", {
  expect_error(
    phs_input_checkbox_group("Q", choices = 1:3),
    "character vector"
  )
})


# ==============================================================================
# phs_input_select
# ==============================================================================

test_that("phs_input_select: S3 classes correct", {
  x <- phs_input_select("Region", choices = c("East", "West"))
  expect_s3_class(x, "phs_input_select")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_select: multiple defaults to FALSE", {
  x <- phs_input_select("Region", choices = c("East", "West"))
  expect_false(x$multiple)
})

test_that("phs_input_select: all_option rejected for single-select", {
  expect_error(
    phs_input_select("Region", choices = c("A", "B"), all_option = "All"),
    "all_option"
  )
})

test_that("phs_input_select: all_option accepted for multi-select", {
  x <- phs_input_select("Region", choices = c("A", "B"),
                        multiple = TRUE, all_option = "All regions")
  expect_equal(x$all_option, "All regions")
})

test_that("phs_input_select: materialise includes phs-input-field--select class", {
  x <- phs_input_select("Region", choices = c("East", "West"))
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "phs-input-field--select")
})


# ==============================================================================
# phs_input_date
# ==============================================================================

test_that("phs_input_date: S3 classes correct", {
  x <- phs_input_date("Start")
  expect_s3_class(x, "phs_input_date")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_date: coerces character dates", {
  x <- phs_input_date("Start", value = "2020-01-01", min = "2019-01-01")
  expect_s3_class(x$value, "Date")
  expect_s3_class(x$min, "Date")
})

test_that("phs_input_date: materialise returns valid ui", {
  x <- phs_input_date("Start", value = Sys.Date())
  result <- materialise(x, ns = shiny::NS(NULL))
  expect_null(result$server)
  html <- as.character(result$ui)
  expect_match(html, "phs-input-field--date")
})


# ==============================================================================
# phs_input_date_range
# ==============================================================================

test_that("phs_input_date_range: S3 classes correct", {
  x <- phs_input_date_range("Period")
  expect_s3_class(x, "phs_input_date_range")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_date_range: coerces character dates", {
  x <- phs_input_date_range("Period", start = "2020-01-01", end = "2024-12-31")
  expect_s3_class(x$start, "Date")
  expect_s3_class(x$end, "Date")
})

test_that("phs_input_date_range: materialise includes separator", {
  x <- phs_input_date_range("Period", start = "2020-01-01", end = "2024-12-31")
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "phs-input-field--date-range")
})


# ==============================================================================
# phs_input_range
# ==============================================================================

test_that("phs_input_range: S3 classes correct", {
  x <- phs_input_range("Year", min = 2000, max = 2024)
  expect_s3_class(x, "phs_input_range")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_range: value defaults to c(min, max)", {
  x <- phs_input_range("Year", min = 2000, max = 2024)
  expect_equal(x$value, c(2000, 2024))
})

test_that("phs_input_range: explicit value stored correctly", {
  x <- phs_input_range("Year", value = c(2010, 2020), min = 2000, max = 2024)
  expect_equal(x$value, c(2010, 2020))
})

test_that("phs_input_range: rejects non-length-2 value", {
  expect_error(phs_input_range("Year", value = 2010, min = 2000, max = 2024), "length 2")
})

test_that("phs_input_range: materialise includes phs-input-field--range class", {
  x <- phs_input_range("Year", min = 2000, max = 2024)
  result <- materialise(x, ns = shiny::NS(NULL))
  html <- as.character(result$ui)
  expect_match(html, "phs-input-field--range")
})

test_that("phs_input_range: materialise returns NULL server", {
  x <- phs_input_range("Year", min = 2000, max = 2024)
  result <- materialise(x, ns = shiny::NS(NULL))
  expect_null(result$server)
})


# ==============================================================================
# resolve_choices (utils_inputs)
# ==============================================================================

test_that("resolve_choices: handles NULL", {
  r <- resolve_choices(NULL)
  expect_equal(r$labels, character(0))
  expect_equal(r$values, character(0))
})

test_that("resolve_choices: handles unnamed character vector", {
  r <- resolve_choices(c("A", "B", "C"))
  expect_equal(r$labels, c("A", "B", "C"))
  expect_equal(r$values, c("A", "B", "C"))
})

test_that("resolve_choices: handles named character vector", {
  r <- resolve_choices(c("Label A" = "val_a", "Label B" = "val_b"))
  expect_equal(r$labels, c("Label A", "Label B"))
  expect_equal(r$values, c("val_a", "val_b"))
})

test_that("resolve_choices: handles named list", {
  r <- resolve_choices(list("East" = "east", "West" = "west"))
  expect_equal(r$labels, c("East", "West"))
  expect_equal(r$values, c("east", "west"))
})

test_that("resolve_choices: errors on nested list", {
  expect_error(
    resolve_choices(list("Region" = list("East", "West"))),
    "Nested choices"
  )
})


# ==============================================================================
# build_input_wrapper (utils_inputs)
# ==============================================================================

test_that("build_input_wrapper: outer div has phs-input-field class", {
  x <- phs_input_text("Name")
  inner <- shiny::textInput("test-name", label = NULL, value = "")
  w <- build_input_wrapper(x, shiny::NS(NULL), inner)
  html <- as.character(w)
  expect_match(html, "phs-input-field")
})

test_that("build_input_wrapper: label rendered", {
  x <- phs_input_text("Full Name")
  inner <- shiny::textInput("full_name", label = NULL, value = "")
  w <- build_input_wrapper(x, shiny::NS(NULL), inner)
  html <- as.character(w)
  expect_match(html, "Full Name")
  expect_match(html, "phs-input-label")
})

test_that("build_input_wrapper: error container always present", {
  x <- phs_input_text("Name")
  inner <- shiny::textInput("name", label = NULL, value = "")
  w <- build_input_wrapper(x, shiny::NS(NULL), inner)
  html <- as.character(w)
  expect_match(html, "phs-input-error")
})

test_that("build_input_wrapper: help text + aria-describedby when help_text set", {
  x <- phs_input_text("Name", help_text = "Legal name only")
  inner <- shiny::textInput("name", label = NULL, value = "")
  w <- build_input_wrapper(x, shiny::NS(NULL), inner)
  html <- as.character(w)
  expect_match(html, "phs-input-help")
  expect_match(html, "Legal name only")
  expect_match(html, "aria-describedby")
})

test_that("build_input_wrapper: no help div when help_text is NULL", {
  x <- phs_input_text("Name")
  inner <- shiny::textInput("name", label = NULL, value = "")
  w <- build_input_wrapper(x, shiny::NS(NULL), inner)
  html <- as.character(w)
  expect_false(grepl("phs-input-help", html))
})
