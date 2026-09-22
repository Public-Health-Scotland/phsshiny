#' Form Utilities
#'
#' @description
#' Internal helper functions for the form system. Handles validation execution,
#' form value collection, submission dispatch, and input update helpers.
#'
#' @name form-utils
#' @keywords internal
NULL


# ==============================================================================
# Value collection
# ==============================================================================

#' Collect all form values from Shiny inputs
#'
#' @description
#' Recursively walks the form descriptor tree and reads each input's current
#' value from the Shiny input object.
#'
#' @param input Shiny input object.
#' @param children List of form descriptors (inputs, sections, steps).
#'
#' @return Named list of field_id -> value.
#' @keywords internal
collect_form_values <- function(input, children, ns = identity) {
  values <- list()

  for (child in children) {
    if (inherits(child, "phs_composite_input")) {
      # Composite: nested values under the composite id
      values[[child$id]] <- collect_form_values(input, child$children, ns = ns)
    } else if (inherits(child, "phs_input")) {
      values[[child$id]] <- input[[ns(child$id)]]
    } else if (inherits(child, c("phs_form_section", "phs_form_step"))) {
      # Sections/steps: flatten children into parent scope
      values <- c(values, collect_form_values(input, child$children, ns = ns))
    }
  }

  values
}


# ==============================================================================
# Form-level validation
# ==============================================================================

#' Validate all form fields and cross-field rules
#'
#' @param values Named list of all form values.
#' @param children List of form descriptors.
#' @param cross_field_rules List of cross-field validation functions or NULL.
#'
#' @return Named list of errors (field_id -> message). Empty list if valid.
#' @keywords internal
validate_form <- function(values, children, cross_field_rules = NULL) {
  errors <- list()

  # Per-field validation
  errors <- c(errors, validate_form_fields(values, children))

  # Cross-field validation
  if (!is.null(cross_field_rules)) {
    for (rule_fn in cross_field_rules) {
      result <- rule_fn(values)
      if (!is.null(result) && is.list(result)) {
        errors <- c(errors, result)
      }
    }
  }

  errors
}


#' Validate individual fields recursively
#'
#' @param values Named list of form values.
#' @param children List of form descriptors.
#'
#' @return Named list of errors (field_id -> message).
#' @keywords internal
validate_form_fields <- function(values, children) {
  errors <- list()

  for (child in children) {
    if (inherits(child, "phs_composite_input")) {
      # Validate composite children against nested values
      sub_values <- values[[child$id]] %||% list()
      sub_errors <- validate_form_fields(sub_values, child$children)
      # Prefix composite id to child errors for namespacing
      if (length(sub_errors) > 0) {
        names(sub_errors) <- paste0(child$id, "-", names(sub_errors))
        errors <- c(errors, sub_errors)
      }
      # Also validate composite-level rules
      if (!is.null(child$rules) && length(child$rules) > 0) {
        composite_error <- validate_single_field(child$id, sub_values, child$rules, values)
        if (!is.null(composite_error)) {
          errors[[child$id]] <- composite_error
        }
      }
    } else if (inherits(child, "phs_input")) {
      error <- validate_single_field(
        child$id, values[[child$id]], child$rules, values
      )
      if (!is.null(error)) {
        errors[[child$id]] <- error
      }
    } else if (inherits(child, c("phs_form_section", "phs_form_step"))) {
      errors <- c(errors, validate_form_fields(values, child$children))
    }
  }

  errors
}


# ==============================================================================
# Input updates (for pre-population)
# ==============================================================================

#' Get the default/empty value for an input type
#'
#' @param descriptor A \code{phs_input} descriptor.
#' @return The type-appropriate default value.
#' @keywords internal
get_input_default <- function(descriptor) {
  switch(descriptor$input_type,
    "text" = "",
    "textarea" = "",
    "select" = character(0),
    "checkbox" = FALSE,
    "checkbox_group" = character(0),
    "date" = character(0),
    "number" = if (!is.null(descriptor$value)) descriptor$value else NA,
    NULL
  )
}


#' Update all form inputs with values or defaults
#'
#' @param session Shiny session.
#' @param ns Namespace function.
#' @param values Named list of field_id -> value. Can be empty list
#'   to reset all fields to their defaults.
#' @param children List of form descriptors.
#'
#' @keywords internal
update_form_inputs <- function(session, ns, values, children) {
  if (is.null(values)) values <- list()

  for (child in children) {
    if (inherits(child, "phs_composite_input")) {
      sub_values <- values[[child$id]]
      if (is.null(sub_values)) sub_values <- list()
      update_form_inputs(session, ns, sub_values, child$children)
    } else if (inherits(child, "phs_input")) {
      value <- if (!is.null(values[[child$id]])) {
        values[[child$id]]
      } else {
        get_input_default(child)
      }
      update_single_input(session, ns(child$id), child, value)
    } else if (inherits(child, c("phs_form_section", "phs_form_step"))) {
      update_form_inputs(session, ns, values, child$children)
    }
  }
}


#' Update a single Shiny input with a value
#'
#' @param session Shiny session.
#' @param input_id Namespaced input ID.
#' @param descriptor The input descriptor.
#' @param value The value to set.
#'
#' @keywords internal
update_single_input <- function(session, input_id, descriptor, value) {
  input_type <- descriptor$input_type

  switch(input_type,
    "text" = shiny::updateTextInput(session, input_id, value = value),
    "textarea" = shiny::updateTextAreaInput(session, input_id, value = value),
    "select" = session$sendInputMessage(input_id, list(value = value)),
    "checkbox" = shiny::updateCheckboxInput(session, input_id, value = value),
    "checkbox_group" = shiny::updateCheckboxGroupInput(session, input_id, selected = value),
    "date" = shiny::updateDateInput(session, input_id, value = value),
    "number" = shiny::updateNumericInput(session, input_id, value = value),
    # composite handled at higher level
    NULL
  )
}


# ==============================================================================
# Function-based value resolution
# ==============================================================================

#' Resolve function-based field values
#'
#' @description
#' Walks the form descriptor tree and, for any input whose \code{value}
#' is a function, calls it (passing \code{session}) and updates the
#' Shiny input with the result. Static values are ignored (they are
#' already rendered server-side by Shiny).
#'
#' @param session Shiny session.
#' @param ns Namespace function.
#' @param children List of form descriptors.
#'
#' @keywords internal
resolve_function_values <- function(session, ns, children) {
  for (child in children) {
    if (inherits(child, "phs_composite_input")) {
      resolve_function_values(session, ns, child$children)
    } else if (inherits(child, "phs_input")) {
      if (is.function(child$value)) {
        resolved <- child$value(session)
        update_single_input(session, ns(child$id), child, resolved)
      }
    } else if (inherits(child, c("phs_form_section", "phs_form_step"))) {
      resolve_function_values(session, ns, child$children)
    }
  }
}


# ==============================================================================
# Submission dispatch
# ==============================================================================

#' Dispatch form submission
#'
#' @description
#' Handles form submission for both callback and declarative modes.
#'
#' @param on_submit Function or \code{phs_action} descriptor.
#' @param values Named list of form values.
#' @param session Shiny session.
#' @param action Character. The action button ID that triggered submission.
#'
#' @keywords internal
dispatch_submit <- function(on_submit, values, session, action = "submit") {
  if (is.null(on_submit)) {
    return(invisible(NULL))
  }

  if (is.function(on_submit)) {
    # Callback mode
    on_submit(values, action)
  } else if (inherits(on_submit, "phs_action")) {
    # Declarative mode
    dispatch_action(on_submit, values, session)
  }
}


#' Execute a declarative phs_action
#'
#' @param action A \code{phs_action} descriptor.
#' @param values Named list of form values.
#' @param session Shiny session.
#'
#' @keywords internal
dispatch_action <- function(action, values, session) {
  result <- NULL

  # Execute API call if specified
  if (!is.null(action$api_call)) {
    # API client integration (mock)
    # TODO add proper API integration
    result <- tryCatch(
      {
        api_client <- session$userData$phs_api_client
        if (!is.null(api_client)) {
          method <- tolower(action$api_call$method)
          endpoint <- action$api_call$endpoint
          api_client[[method]](endpoint, body = values)
        } else {
          # No API client configured - return values as mock result
          values
        }
      },
      error = function(e) {
        # A failed call reports through the form's own feedback and
        # yields no result, so the caller sees NULL rather than an error.
        if (!is.null(action$on_error)) {
          handle_action_feedback(action$on_error, e, session)
        }
        NULL
      }
    )
  }

  # Handle success
  if (!is.null(result) && !is.null(action$on_success)) {
    handle_action_feedback(action$on_success, result, session)
  }

  # Navigate if specified
  if (!is.null(result) && !is.null(action$navigate)) {
    nav_path <- action$navigate
    # Interpolate template variables from result
    if (is.list(result)) {
      for (key in names(result)) {
        nav_path <- gsub(
          paste0("\\{", key, "\\}"),
          as.character(result[[key]]),
          nav_path
        )
      }
    }
    session$sendCustomMessage("phs-navigate", nav_path)
  }

  invisible(result)
}


#' Handle action feedback (success/error)
#'
#' @param feedback List, function, or character describing feedback.
#' @param data The result or error object.
#' @param session Shiny session.
#'
#' @keywords internal
handle_action_feedback <- function(feedback, data, session) {
  if (is.function(feedback)) {
    feedback(data)
  }
}


# ==============================================================================
# Error display helpers
# ==============================================================================

#' Build error summary UI for form-level display
#'
#' @param errors Named list of field_id -> error message.
#' @param ns Namespace function for building correct element IDs.
#' @param children List of form descriptor children (used to look up labels).
#' @return An htmltools tagList.
#' @keywords internal
build_error_summary <- function(errors, ns = identity, children = NULL) {
  if (length(errors) == 0) {
    return(NULL)
  }

  # Build field_id -> label lookup from input descriptors
  label_map <- list()
  if (!is.null(children)) {
    inputs <- extract_form_inputs(children)
    for (inp in inputs) {
      label_map[[inp$id]] <- inp$label
    }
  }

  error_items <- lapply(names(errors), function(field_id) {
    ns_id <- ns(field_id)
    label <- label_map[[field_id]] %||% field_id
    htmltools::tags$li(
      htmltools::tags$a(
        href = paste0("#", ns_id),
        onclick = sprintf(
          paste0(
            "event.preventDefault(); ",
            "var el = document.getElementById('%s'); ",
            "if(el){el.focus(); ",
            "el.scrollIntoView({behavior:'smooth',block:'center'});}"
          ),
          ns_id
        ),
        paste0(label, ": ", errors[[field_id]])
      )
    )
  })

  htmltools::tags$div(
    class = "phs-form-error-summary",
    role = "alert",
    `aria-live` = "assertive",
    htmltools::tags$p(
      class = "phs-form-error-heading",
      sprintf(
        "There %s %d %s in this form",
        if (length(errors) == 1) "is" else "are",
        length(errors),
        if (length(errors) == 1) "error" else "errors"
      )
    ),
    htmltools::tags$ul(error_items)
  )
}


# ==============================================================================
# Input extraction helpers
# ==============================================================================

#' Extract all input descriptors from a form descriptor tree
#'
#' @description
#' Recursively collects all \code{phs_input} descriptors from a form's
#' children, including those nested inside sections, steps, and composites.
#'
#' @param children List of form descriptors.
#' @return Flat list of \code{phs_input} descriptors.
#' @keywords internal
extract_form_inputs <- function(children) {
  inputs <- list()

  for (child in children) {
    if (inherits(child, "phs_composite_input")) {
      inputs <- c(inputs, list(child), extract_form_inputs(child$children))
    } else if (inherits(child, "phs_input")) {
      inputs <- c(inputs, list(child))
    } else if (inherits(child, c("phs_form_section", "phs_form_step"))) {
      inputs <- c(inputs, extract_form_inputs(child$children))
    }
  }

  inputs
}
