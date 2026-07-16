#' Form validation rules
#'
#' @description
#' Declarative validation rule constructors for form inputs. Rules are inert
#' list objects that describe validation constraints. They are evaluated by
#' the form system both client-side (for immediate feedback) and server-side
#' (for authoritative validation).
#'
#' @section Rule types:
#' \itemize{
#'   \item \strong{required} - the field must have a non-empty value
#'   \item \strong{max_length} - maximum character count
#'   \item \strong{min_length} - minimum character count
#'   \item \strong{pattern} - regex pattern match
#'   \item \strong{email} - valid email format
#'   \item \strong{url} - valid URL format
#'   \item \strong{min_value} - minimum numeric value
#'   \item \strong{max_value} - maximum numeric value
#'   \item \strong{custom} - arbitrary validation function
#' }
#'
#' @section Conditional rules:
#' Rules can be made conditional using the \code{when} parameter:
#' \preformatted{
#' required(when = function(all_values) all_values$type == "external")
#' }
#'
#' @name form-rules
#' @keywords internal
NULL


#' Required field rule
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
#' phs_input_text("name", "Name", rules = list(required()))
#'
#' # Conditional: only required when type is "external"
#' phs_input_text("url", "URL", rules = list(
#'   required(when = function(all_values) all_values$type == "external")
#' ))
#' }
#'
#' @family form-rules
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


#' Maximum length rule
#'
#' @param value Integer. Maximum character count.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_input_text("Title", rules = list(max_length(100)))
#' }
#'
#' @family form-rules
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


#' Minimum length rule
#'
#' @param value Integer. Minimum character count.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_input_text("Title", rules = list(min_length(3)))
#' }
#'
#' @family form-rules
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


#' Pattern match rule
#'
#' @param regex Character. Regular expression to match against.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_input_text("Postcode", rules = list(pattern("^[A-Z]{1,2}[0-9]")))
#' }
#'
#' @family form-rules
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


#' Email format rule
#'
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_input_text("Email", rules = list(required(), email()))
#' }
#'
#' @family form-rules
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


#' URL format rule
#'
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_input_text("Website", rules = list(url_rule()))
#' }
#'
#' @family form-rules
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


#' Minimum value rule
#'
#' @param value Numeric. Minimum allowed value.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_input_number("Age", rules = list(min_value(0)))
#' }
#'
#' @family form-rules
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


#' Maximum value rule
#'
#' @param value Numeric. Maximum allowed value.
#' @param message Character or \code{NULL}. Custom error message.
#'
#' @return A validation rule list.
#'
#' @examples
#' \dontrun{
#' phs_input_number("Age", rules = list(max_value(120)))
#' }
#'
#' @family form-rules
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


#' Custom validation rule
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
#' phs_input_text("title", "Title", rules = list(
#'   custom(function(value, all_values) {
#'     if (nchar(value) > 0 && !grepl("^[A-Z]", value)) {
#'       "Must start with an uppercase letter"
#'     }
#'   })
#' ))
#' }
#'
#' @family form-rules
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


# ==============================================================================
# Client-side rule serialisation
# ==============================================================================

#' Serialise rules to JSON for client-side validation
#'
#' @description
#' Converts a list of validation rules to a JSON string for the
#' \code{data-rules} attribute on form field wrappers. Only includes
#' rules that can be checked client-side (excludes \code{custom} and
#' rules with \code{when} conditions).
#'
#' @param rules List of \code{phs_form_rule} objects, or \code{NULL}.
#'
#' @return A JSON string, or \code{NULL} if no client-checkable rules exist.
#' @keywords internal
rules_to_client_json <- function(rules) {
  if (is.null(rules) || length(rules) == 0) {
    return(NULL)
  }

  client_types <- c(
    "required", "max_length", "min_length", "pattern",
    "email", "url", "min", "max"
  )

  client_rules <- Filter(function(r) {
    r$type %in% client_types && is.null(r$when)
  }, rules)

  if (length(client_rules) == 0) {
    return(NULL)
  }

  jsonlite::toJSON(
    lapply(client_rules, function(r) {
      out <- list(type = r$type, message = r$message)
      if (!is.null(r$value)) out$value <- r$value
      out
    }),
    auto_unbox = TRUE
  )
}


# ==============================================================================
# Validation execution (internal)
# ==============================================================================

#' Check if a value is "empty" for validation purposes
#'
#' @param value Any value to check.
#' @return Logical. TRUE if the value is considered empty.
#' @keywords internal
is_empty_value <- function(value) {
  if (is.null(value)) {
    return(TRUE)
  }

  if (is.character(value) && length(value) == 1 && (is.na(value) || trimws(value) == "")) {
    return(TRUE)
  }
  if (is.character(value) && length(value) == 0) {
    return(TRUE)
  }
  if (is.logical(value) && length(value) == 1 && is.na(value)) {
    return(TRUE)
  }
  FALSE
}


#' Validate a single field value against its rules
#'
#' @param field_id Character. The field identifier (for error mapping).
#' @param value The current field value.
#' @param rules List of \code{phs_form_rule} objects.
#' @param all_values Named list of all form field values.
#'
#' @return \code{NULL} if valid, or a character error message string.
#' @keywords internal
validate_single_field <- function(field_id, value, rules, all_values) {
  if (is.null(rules) || length(rules) == 0) {
    return(NULL)
  }

  for (rule in rules) {
    # Check conditional (when)
    if (!is.null(rule$when) && !isTRUE(rule$when(all_values))) next

    error <- switch(rule$type,
      "required" = if (is_empty_value(value)) rule$message,
      "max_length" = if (!is_empty_value(value) &&
                           nchar(as.character(value)) > rule$value) {
        rule$message
      },
      "min_length" = if (!is_empty_value(value) &&
                           nchar(as.character(value)) < rule$value) {
        rule$message
      },
      "pattern" = if (!is_empty_value(value) &&
                        !grepl(rule$value, as.character(value))) {
        rule$message
      },
      "email" = if (!is_empty_value(value) &&
                      !grepl("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", as.character(value), perl = TRUE)) {
        rule$message
      },
      "url" = if (!is_empty_value(value) && !grepl("^https?://", as.character(value))) rule$message,
      "min" = if (!is_empty_value(value) && is.numeric(value) && value < rule$value) rule$message,
      "max" = if (!is_empty_value(value) && is.numeric(value) && value > rule$value) rule$message,
      "custom" = rule$func(value, all_values),
      NULL
    )

    if (!is.null(error)) {
      return(error)
    }
  }

  NULL
}
