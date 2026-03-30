#' Required Field Rule
#'
#' @description
#' Creates a validation rule that requires a non-empty value.
#'
#' @param message Character or \code{NULL}. Custom error message.
#'   Default: \code{"This field is required"}.
#' @param when Function or \code{NULL}. Conditional function receiving
#'   \code{all_values} (named list of all form field values). If provided,
#'   the rule only applies when the function returns \code{TRUE}.
#'   Default: \code{NULL} (always applies).
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_text_input("name", "Name", rules = list(required()))
#'
#' # Conditional: only required when type is "external"
#' phs_text_input("url", "URL", rules = list(
#'   required(when = function(all_values) all_values$type == "external")
#' ))
#' }
#'
#' @export
required <- function(message = NULL, when = NULL) {
  if (!is.null(when) && !is.function(when)) {
    stop("'when' must be a function or NULL", call. = FALSE)
  }
  structure(
    list(
      type = "required",
      message = message %||% "This field is required",
      when = when
    ),
    class = "phs_form_rule"
  )
}


#' Maximum Length Rule
#'
#' @param value Integer. Maximum character count.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @export
max_length <- function(value, message = NULL) {
  validate_numeric(value, "value", min = 1)
  structure(
    list(
      type = "max_length",
      value = as.integer(value),
      message = message %||% sprintf("Must be at most %d characters", value)
    ),
    class = "phs_form_rule"
  )
}


#' Minimum Length Rule
#'
#' @param value Integer. Minimum character count.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @export
min_length <- function(value, message = NULL) {
  validate_numeric(value, "value", min = 0)
  structure(
    list(
      type = "min_length",
      value = as.integer(value),
      message = message %||% sprintf("Must be at least %d characters", value)
    ),
    class = "phs_form_rule"
  )
}


#' Pattern Match Rule
#'
#' @param regex Character. Regular expression to match against.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @export
pattern <- function(regex, message = NULL) {
  validate_string(regex, "regex")
  structure(
    list(
      type = "pattern",
      value = regex,
      message = message %||% "Invalid format"
    ),
    class = "phs_form_rule"
  )
}


#' Email Format Rule
#'
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @export
email <- function(message = NULL) {
  structure(
    list(
      type = "email",
      message = message %||% "Must be a valid email address"
    ),
    class = "phs_form_rule"
  )
}


#' URL Format Rule
#'
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @export
url_rule <- function(message = NULL) {
  structure(
    list(
      type = "url",
      message = message %||% "Must be a valid URL"
    ),
    class = "phs_form_rule"
  )
}


#' Minimum Value Rule
#'
#' @param value Numeric. Minimum allowed value.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @export
min_value <- function(value, message = NULL) {
  validate_numeric(value, "value")
  structure(
    list(
      type = "min",
      value = value,
      message = message %||% sprintf("Must be at least %s", value)
    ),
    class = "phs_form_rule"
  )
}


#' Maximum Value Rule
#'
#' @param value Numeric. Maximum allowed value.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @export
max_value <- function(value, message = NULL) {
  validate_numeric(value, "value")
  structure(
    list(
      type = "max",
      value = value,
      message = message %||% sprintf("Must be at most %s", value)
    ),
    class = "phs_form_rule"
  )
}


#' Custom Validation Rule
#'
#' @description
#' Creates a validation rule with an arbitrary R function. The function
#' receives the field value and all form values, and should return
#' \code{NULL} (valid) or an error message string (invalid).
#'
#' @param func Function with signature \code{function(value, all_values)}.
#'   Must return \code{NULL} for valid input or a character string error
#'   message for invalid input.
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_text_input("title", "Title", rules = list(
#'   custom(function(value, all_values) {
#'     if (nchar(value) > 0 && !grepl("^[A-Z]", value)) {
#'       "Must start with an uppercase letter"
#'     }
#'   })
#' ))
#' }
#'
#' @export
custom <- function(func) {
  validate_function(func, "func")
  structure(
    list(
      type = "custom",
      func = func
    ),
    class = "phs_form_rule"
  )
}
