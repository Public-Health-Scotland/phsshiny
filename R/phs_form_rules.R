#' Form validation rules
#'
#' @description
#' Validation for form inputs is declared as a named list on the input's
#' \code{rules} argument. Each name is a rule, and each value is either the
#' setting for that rule or a list carrying a custom message or a condition.
#'
#' \preformatted{
#' phs_input_text("Postcode", rules = list(required = TRUE, min_length = 5))
#' }
#'
#' Rules are inert. They are evaluated by the form system in the browser for
#' immediate feedback, and again on the server (authoritative).
#'
#' @section Supported rules:
#' Every rule the package supports is listed here. Nothing else is accepted,
#' and an unknown rule name is an error naming the rule and listing the valid
#' set.
#'
#' \tabular{llll}{
#'   \strong{Rule} \tab \strong{Value} \tab \strong{In browser} \tab \strong{Default message} \cr
#'   \code{required} \tab \code{TRUE} or \code{FALSE} \tab yes \tab This field is required \cr
#'   \code{min_length} \tab whole number \tab yes \tab Must be at least n characters \cr
#'   \code{max_length} \tab whole number \tab yes \tab Must be at most n characters \cr
#'   \code{pattern} \tab regular expression \tab yes \tab Invalid format \cr
#'   \code{email} \tab \code{TRUE} or \code{FALSE} \tab yes \tab Must be a valid email address \cr
#'   \code{url} \tab \code{TRUE} or \code{FALSE} \tab yes \tab Must be a valid URL \cr
#'   \code{min_value} \tab number \tab yes \tab Must be at least n \cr
#'   \code{max_value} \tab number \tab yes \tab Must be at most n \cr
#'   \code{custom} \tab function \tab no, server only \tab supplied by the function
#' }
#'
#' Setting a \code{TRUE} or \code{FALSE} rule to \code{FALSE} removes it, so a
#' rule can be switched off without restructuring the list.
#'
#' @section Two ways to write a rule:
#' The short form gives the rule its setting and uses the default message.
#'
#' \preformatted{
#' rules = list(required = TRUE, min_length = 3, pattern = "^[A-Z]")
#' }
#'
#' The long form is a list, used when a custom message or a condition is
#' needed. It takes \code{value}, \code{message} and \code{when}, all optional
#' except \code{value} for rules that need one.
#'
#' \preformatted{
#' rules = list(
#'   required = list(message = "Enter a postcode"),
#'   pattern  = list(value = "^[A-Z]\{1,2\}[0-9]", message = "Not a postcode")
#' )
#' }
#'
#' The two forms can be mixed in one list.
#'
#' @section Conditional rules:
#' Any rule accepts \code{when}, a function receiving the named list of all
#' form values. The rule applies only when that function returns \code{TRUE}.
#'
#' \preformatted{
#' rules = list(
#'   required = list(
#'     when = function(all_values) all_values$type == "external"
#'   )
#' )
#' }
#'
#' A rule carrying \code{when} is checked on the server only, because the
#' browser does not have the other field values at the time it checks.
#'
#' @section Custom rules:
#' \code{custom} takes a function of \code{value} and \code{all_values}. It
#' returns \code{NULL} when the value is acceptable, or the error message to
#' show.
#'
#' \preformatted{
#' rules = list(
#'   custom = function(value, all_values) \{
#'     if (nchar(value) > 0 && !grepl("^[A-Z]", value)) \{
#'       "Must start with a capital letter"
#'     \}
#'   \}
#' )
#' }
#'
#' @section Order:
#' Rules are checked in the order written, and the first failure is the message
#' shown. Putting \code{required} first gives the clearest message for an empty
#' field.
#'
#' @examples
#' phs_input_text("Name", rules = list(required = TRUE, max_length = 100))
#'
#' phs_input_number("Age", rules = list(min_value = 0, max_value = 120))
#'
#' phs_input_text(
#'   "Postcode",
#'   rules = list(
#'     required = list(message = "Enter a postcode"),
#'     pattern  = list(value = "^[A-Z]{1,2}[0-9]", message = "Not a postcode")
#'   )
#' )
#'
#' @name form_rules
NULL


# ==============================================================================
# Rule specifications
# ==============================================================================

# The supported rules, and the only place their names, value handling and
# default messages are defined. The reference table in the documentation above
# and the browser-side checker in inst/www/js/phs-form-validation.js are both
# locked to this list by tests/testthat/test-form_rules_reference.R, so a rule
# cannot be added in one place and forgotten in another.
#
# Fields:
#   takes_value  does the rule need a value, or is it just on or off
#   client       can the browser check it without the other field values
#   check        validates the supplied value and returns it coerced
#   message      builds the default message from the coerced value
rule_specs <- function() {
  list(
    required = list(
      takes_value = FALSE, client = TRUE,
      message = function(value) "This field is required"
    ),
    min_length = list(
      takes_value = TRUE, client = TRUE,
      check = function(value, arg) {
        validate_numeric(value, arg, min = 0)
        as.integer(value)
      },
      message = function(value) {
        sprintf("Must be at least %d characters", value)
      }
    ),
    max_length = list(
      takes_value = TRUE, client = TRUE,
      check = function(value, arg) {
        validate_numeric(value, arg, min = 1)
        as.integer(value)
      },
      message = function(value) {
        sprintf("Must be at most %d characters", value)
      }
    ),
    pattern = list(
      takes_value = TRUE, client = TRUE,
      check = function(value, arg) {
        validate_string(value, arg)
        value
      },
      message = function(value) "Invalid format"
    ),
    email = list(
      takes_value = FALSE, client = TRUE,
      message = function(value) "Must be a valid email address"
    ),
    url = list(
      takes_value = FALSE, client = TRUE,
      message = function(value) "Must be a valid URL"
    ),
    min_value = list(
      takes_value = TRUE, client = TRUE,
      check = function(value, arg) {
        validate_numeric(value, arg)
        value
      },
      message = function(value) sprintf("Must be at least %s", value)
    ),
    max_value = list(
      takes_value = TRUE, client = TRUE,
      check = function(value, arg) {
        validate_numeric(value, arg)
        value
      },
      message = function(value) sprintf("Must be at most %s", value)
    ),
    custom = list(
      takes_value = TRUE, client = FALSE,
      check = function(value, arg) {
        validate_function(value, arg)
        value
      },
      message = function(value) NULL
    )
  )
}


# Rule names the browser can check on its own.
client_rule_types <- function() {
  specs <- rule_specs()
  names(specs)[vapply(specs, function(s) isTRUE(s$client), logical(1))]
}


# ==============================================================================
# Building rules from the declarative list
# ==============================================================================

#' Normalise a declarative rules list into rule objects
#'
#' @description
#' Turns the named list written on an input's \code{rules} argument into a list of
#' \code{phs_form_rule} objects for the validation engine. Accepts the short form
#' (\code{min_length = 3}) and the long form
#' (\code{min_length = list(value = 3, message = "Too short")}) for every rule.
#'
#' Called by each input constructor, so an invalid rule is reported when the
#' descriptor is written rather than when the form runs.
#'
#' @param rules Named list, or \code{NULL}.
#' @param arg_name Character. Argument name used in error messages.
#'
#' @return A list of \code{phs_form_rule} objects, or \code{NULL} when there are none.
#' @keywords internal
build_rules <- function(rules, arg_name = "rules") {
  if (is.null(rules)) {
    return(NULL)
  }
  if (!is.list(rules)) {
    stop(
      sprintf("`%s` must be a named list of validation rules.", arg_name),
      call. = FALSE
    )
  }
  if (length(rules) == 0) {
    return(NULL)
  }

  names_given <- names(rules)
  if (is.null(names_given) || any(!nzchar(names_given))) {
    stop(
      sprintf(
        paste0(
          "Every entry in `%s` must be named after a rule, for example ",
          "list(required = TRUE, min_length = 3). Valid rules are: %s."
        ),
        arg_name, paste(names(rule_specs()), collapse = ", ")
      ),
      call. = FALSE
    )
  }

  specs <- rule_specs()
  built <- list()
  for (i in seq_along(rules)) {
    rule_name <- names_given[[i]]
    spec <- specs[[rule_name]]
    if (is.null(spec)) {
      stop(
        sprintf(
          "Unknown validation rule \"%s\" in `%s`. Valid rules are: %s.",
          rule_name, arg_name, paste(names(specs), collapse = ", ")
        ),
        call. = FALSE
      )
    }
    rule <- build_single_rule(rule_name, rules[[i]], spec, arg_name)
    if (!is.null(rule)) {
      built[[length(built) + 1L]] <- rule
    }
  }

  if (length(built) == 0) NULL else built
}


# Build one rule object from its entry in the rules list. Returns NULL when the
# rule is switched off, for example required = FALSE.
build_single_rule <- function(rule_name, entry, spec, arg_name) {
  arg <- sprintf("%s$%s", arg_name, rule_name)
  parts <- split_rule_entry(entry, spec, arg)

  # An on-or-off rule set to FALSE is simply absent.
  if (!isTRUE(spec$takes_value) && identical(parts$value, FALSE)) {
    return(NULL)
  }

  value <- NULL
  if (isTRUE(spec$takes_value)) {
    if (is.null(parts$value)) {
      stop(
        sprintf(
          "Rule \"%s\" needs a value, for example %s = %s.",
          rule_name, rule_name, rule_value_hint(rule_name)
        ),
        call. = FALSE
      )
    }
    value <- spec$check(parts$value, arg)
  } else if (!is.null(parts$value) && !identical(parts$value, TRUE)) {
    stop(
      sprintf(
        "Rule \"%s\" is either on or off, so its value must be TRUE or FALSE.",
        rule_name
      ),
      call. = FALSE
    )
  }

  if (!is.null(parts$when) && !is.function(parts$when)) {
    stop(
      sprintf("`when` on rule \"%s\" must be a function.", rule_name),
      call. = FALSE
    )
  }
  if (!is.null(parts$message)) {
    validate_string(parts$message, sprintf("%s message", arg))
  }

  rule <- list(
    type = rule_name,
    value = value,
    message = parts$message %||% spec$message(value),
    when = parts$when
  )
  # A custom rule carries its function where the engine expects to find it.
  if (identical(rule_name, "custom")) {
    rule$func <- value
    rule$value <- NULL
  }

  structure(rule, class = "phs_form_rule")
}


# Split a rules-list entry into value, message and when. The long form is a
# plain list, the short form is the value itself. A function is always a value,
# never a long form, so the `custom` rule stays unambiguous.
split_rule_entry <- function(entry, spec, arg) {
  is_long_form <- is.list(entry) && !is.function(entry) &&
    !inherits(entry, "phs_form_rule")

  if (!is_long_form) {
    return(list(value = entry, message = NULL, when = NULL))
  }

  allowed <- c("value", "message", "when")
  unknown <- setdiff(names(entry), allowed)
  if (length(unknown) > 0) {
    stop(
      sprintf(
        "Unknown setting%s %s in `%s`. A rule accepts %s.",
        if (length(unknown) > 1) "s" else "",
        paste(sprintf("\"%s\"", unknown), collapse = ", "),
        arg, paste(allowed, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  list(value = entry$value, message = entry$message, when = entry$when)
}


# A short example value, used only to make the missing-value error concrete.
rule_value_hint <- function(rule_name) {
  switch(rule_name,
    min_length = "3",
    max_length = "100",
    pattern    = "\"^[A-Z]\"",
    min_value  = "0",
    max_value  = "100",
    custom     = "function(value, all_values) NULL",
    "..."
  )
}


# ==============================================================================
# Client-side rule serialisation
# ==============================================================================

#' Serialise rules to JSON for client-side validation
#'
#' @description
#' Converts a list of validation rules to a JSON string for the
#' \code{data-rules} attribute on form field wrappers. Only includes rules the
#' browser can check on its own, so \code{custom} rules and any rule carrying a
#' \code{when} condition are left to the server.
#'
#' @param rules List of \code{phs_form_rule} objects, or \code{NULL}.
#'
#' @return A JSON string, or \code{NULL} if no client-checkable rules exist.
#' @keywords internal
rules_to_client_json <- function(rules) {
  if (is.null(rules) || length(rules) == 0) {
    return(NULL)
  }

  client_types <- client_rule_types()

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


# Deliberately permissive. The address has to look like a local part, an
# at sign and a dotted domain, with no spaces. Anything stricter rejects
# addresses that are valid in practice.
EMAIL_PATTERN <- "^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$"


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
    # Skip a conditional rule whose condition is not met.
    if (!is.null(rule$when) && !isTRUE(rule$when(all_values))) next

    # Every rule apart from "required" and "custom" only has an opinion
    # about a value that is actually there, so the emptiness test is made
    # once here rather than repeated in each branch.
    filled <- !is_empty_value(value)
    text <- as.character(value)

    error <- switch(rule$type,
      "required" = if (!filled) rule$message,
      "max_length" = if (filled && nchar(text) > rule$value) rule$message,
      "min_length" = if (filled && nchar(text) < rule$value) rule$message,
      "pattern" = if (filled && !grepl(rule$value, text)) rule$message,
      "email" = if (filled && !grepl(EMAIL_PATTERN, text, perl = TRUE)) rule$message,
      "url" = if (filled && !grepl("^https?://", text)) rule$message,
      "min_value" = if (filled && is.numeric(value) && value < rule$value) rule$message,
      "max_value" = if (filled && is.numeric(value) && value > rule$value) rule$message,
      "custom" = rule$func(value, all_values),
      NULL
    )

    if (!is.null(error)) {
      return(error)
    }
  }

  NULL
}
