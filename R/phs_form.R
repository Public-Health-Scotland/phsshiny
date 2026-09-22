#' Form Descriptors
#'
#' @description
#' Declarative form system for phsshiny. Forms follow the same descriptor
#' pattern as other content descriptors: \code{phs_form()} creates an object
#' that the framework materialises into Shiny UI and server code.
#'
#' Users declare \emph{what} inputs they need and the form system handles
#' \emph{how} with validation, state management, and submission plumbing
#' automatically.
#'
#' @section Submission modes:
#' \itemize{
#'   \item \strong{Declarative}: \code{on_submit = phs_action(...)} - no server
#'     code needed, the framework handles API calls, toasts, and navigation.
#'   \item \strong{Callback}: \code{on_submit = function(values, action) \{ ... \}}
#'     - provides full control for complex submission logic.
#' }
#'
#' @section Multi-step forms:
#' When the component includes \code{phs_form_step()} descriptors, the form
#' renders as a multi-step wizard with step indicator, next/previous navigation,
#' and per-step validation.
#'
#' @section Lifecycle:
#' \strong{Experimental.} Form rendering and client-side validation are
#' stable. The submission back-end (server-side validation, uploads, multi-step
#' state retention) is still under active development. Forms are suitable
#' for prototypes but not testing or production.
#'
#' @name form-descriptors
#' @keywords internal
NULL


# ==============================================================================
# phs_form
# ==============================================================================

#' Create a form descriptor (in development)
#'
#' @description
#' Defines a form container with inputs, validation, and submission handling.
#' Forms are content-level descriptors that can be placed inside
#' \code{phs_section()} or \code{phs_page()}.
#'
#' @param id Character. Unique form identifier.
#' @param ... Form children: \code{phs_input} descriptors,
#'   \code{phs_form_section()}, \code{phs_form_step()}, or
#'   \code{phs_form_actions()}.
#' @param on_submit Function or \code{phs_action} descriptor. Submission
#'   handler. Function signature: \code{function(values, action)} where
#'   \code{values} is a named list and \code{action} is the button ID.
#'   Alternatively, use \code{phs_action()} for declarative submission.
#' @param validation List of functions or \code{NULL}. Cross-field validation
#'   rules. Each function receives \code{all_values} and returns \code{NULL}
#'   (valid) or a named list of errors (\code{field_id -> message}).
#' @param auto_save Logical. Enable auto-save of form state?
#'   Default: \code{FALSE}.
#' @param title Character or \code{NULL}. Form heading.
#' @param description Character or \code{NULL}. Form description.
#' @param success_title Character or \code{NULL}. Heading shown in the
#'   success view after a successful submission. Default:
#'   \code{"Submission complete"}.
#' @param success_message Character or \code{NULL}. Body text shown in the
#'   success view. Default: \code{"Your form has been submitted successfully."}.
#'
#' @return An object of class \code{c("phs_form", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' # Simple form with callback submission
#' phs_form(
#'   id = "register",
#'   phs_input_text("Product Title",
#'     rules = list(required = TRUE, max_length = 200)
#'   ),
#'   phs_input_select("Product Type",
#'     choices = c("Dashboard", "Report", "API")
#'   ),
#'   phs_input_textarea("Description",
#'     rules = list(required = TRUE, max_length = 500)
#'   ),
#'   phs_form_actions(submit = "Register"),
#'   on_submit = function(values, action) {
#'     api$post("/products", body = values)
#'   }
#' )
#'
#' # Dynamic field value (function called on form load)
#' phs_form(
#'   id = "edit",
#'   phs_input_text("Title",
#'     value = function(session) get_product_title(session)
#'   ),
#'   on_submit = function(values, action) {
#'     ...
#'   }
#' )
#'
#' # Multi-step form
#' phs_form(
#'   id = "register",
#'   phs_form_step(
#'     "Type",
#'     phs_input_select("Product Type",
#'       choices = c("Dashboard", "Report")
#'     )
#'   ),
#'   phs_form_step(
#'     "Details",
#'     phs_input_text("Title", rules = list(required = TRUE)),
#'     phs_input_textarea("Description")
#'   ),
#'   on_submit = function(values, action) {
#'     ...
#'   }
#' )
#' }
#'
#' @inheritSection form-descriptors Lifecycle
#' @family forms
#' @keywords internal
phs_form <- function(id, ..., on_submit = NULL, validation = NULL,
                     auto_save = FALSE, title = NULL,
                     description = NULL,
                     success_title = "Submission complete",
                     success_message = "Your form has been submitted successfully.") {
  validate_string(id, "id")
  validate_string(title, "title", allow_null = TRUE)
  validate_string(description, "description", allow_null = TRUE)
  validate_logical(auto_save, "auto_save")
  validate_string(success_title, "success_title", allow_null = TRUE)
  validate_string(success_message, "success_message", allow_null = TRUE)

  # Validate on_submit
  if (!is.null(on_submit)) {
    if (!is.function(on_submit) && !inherits(on_submit, "phs_action")) {
      stop("'on_submit' must be a function or phs_action() descriptor", call. = FALSE)
    }
  }

  # Validate cross-field validation
  if (!is.null(validation)) {
    if (!is.list(validation)) {
      stop("'validation' must be a list of functions", call. = FALSE)
    }
    for (i in seq_along(validation)) {
      if (!is.function(validation[[i]])) {
        stop(sprintf("'validation[[%d]]' must be a function", i), call. = FALSE)
      }
    }
  }

  # Collect and validate children
  children <- list(...)
  check_children(
    children,
    caller = "phs_form",
    valid_classes = c(
      "phs_input", "phs_form_section",
      "phs_form_step", "phs_form_actions"
    ),
    known_params = c(
      "id", "on_submit", "validation", "auto_save",
      "title", "description", "success_title", "success_message"
    )
  )

  # Auto-inject default phs_form_actions if none provided (B6)
  has_actions <- any(vapply(children, inherits, logical(1), "phs_form_actions"))
  if (!has_actions) {
    children <- c(children, list(phs_form_actions()))
  }

  structure(
    list(
      id = id,
      children = children,
      on_submit = on_submit,
      validation = validation,
      auto_save = auto_save,
      title = title,
      description = description,
      success_title = success_title,
      success_message = success_message
    ),
    class = c("phs_form", "phs_content")
  )
}


# ==============================================================================
# phs_form_section
# ==============================================================================

#' Form section (in development)
#'
#' @description
#' Visual grouping of related fields within a form. Renders as a fieldset
#' with a legend.
#'
#' @param title Character. Section heading.
#' @param ... Form input descriptors within this section.
#' @param description Character or \code{NULL}. Section description.
#'
#' @return A \code{phs_form_section} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_form_section("Contact details",
#'   phs_input_text("email", "Email", rules = list(required = TRUE, email = TRUE)),
#'   phs_input_text("phone", "Phone"),
#'   description = "Who should we contact about this?"
#' )
#' }
#'
#' @inheritSection form-descriptors Lifecycle
#' @family forms
#' @keywords internal
phs_form_section <- function(title, ..., description = NULL) {
  validate_string(title, "title")
  validate_string(description, "description", allow_null = TRUE)

  children <- list(...)
  check_children(
    children,
    caller        = "phs_form_section",
    valid_classes = "phs_input",
    known_params  = c("title", "description")
  )

  structure(
    list(
      title = title,
      children = children,
      description = description
    ),
    class = c("phs_form_section", "phs_descriptor")
  )
}


# ==============================================================================
# phs_form_step
# ==============================================================================

#' Form step (in development)
#'
#' @description
#' Defines a step in a multi-step form wizard. Steps are shown one at a time
#' with a progress indicator. Fields in all steps are always present in the
#' DOM (just hidden) so values are preserved across steps.
#'
#' @param title Character. Step title shown in the progress indicator.
#' @param ... Form input descriptors within this step.
#' @param description Character or \code{NULL}. Step description.
#' @param icon Character or \code{NULL}. A \pkg{bsicons} icon name.
#'
#' @return A \code{phs_form_step} descriptor.
#'
#' @inheritSection form-descriptors Lifecycle
#' @family forms
#' @keywords internal
phs_form_step <- function(title, ..., description = NULL, icon = NULL) {
  validate_string(title, "title")
  validate_string(description, "description", allow_null = TRUE)
  validate_string(icon, "icon", allow_null = TRUE)

  children <- list(...)
  check_children(
    children,
    caller        = "phs_form_step",
    valid_classes = "phs_input",
    known_params  = c("title", "description", "icon")
  )

  structure(
    list(
      title = title,
      children = children,
      description = description,
      icon = icon
    ),
    class = c("phs_form_step", "phs_descriptor")
  )
}


# ==============================================================================
# phs_form_actions
# ==============================================================================

#' Form action buttons (in development)
#'
#' @description
#' Defines the action button bar at the bottom of a form. At minimum,
#' includes a submit button. Optionally includes cancel and reset buttons.
#'
#' @param submit Character or logical. Submit button label. \code{TRUE}
#'   (default) uses \code{"Submit"}, a character string sets a custom label.
#' @param reset Character, logical, or \code{NULL}. Reset button label.
#'   \code{NULL} (default) hides the button, \code{TRUE} uses
#'   \code{"Clear form"}, a character string sets a custom label.
#' @param submit_icon Character or \code{NULL}. A \pkg{bsicons} icon name
#'   for the submit button.
#' @param align Character. Button alignment: \code{"left"}, \code{"right"},
#'   or \code{"center"}. Default: \code{"right"}.
#'
#' @return A \code{phs_form_actions} descriptor.
#'
#' @examples
#' \dontrun{
#' # Default submit button
#' phs_form_actions()
#'
#' # Custom labels
#' phs_form_actions(
#'   submit = "Register Product",
#'   reset = "Clear Form",
#'   submit_icon = "send",
#'   align = "right"
#' )
#' }
#'
#' @inheritSection form-descriptors Lifecycle
#' @family forms
#' @keywords internal
phs_form_actions <- function(submit = TRUE, reset = NULL,
                             submit_icon = NULL, align = "right") {
  # Resolve submit label
  if (isTRUE(submit)) {
    submit_label <- "Submit"
  } else if (is.character(submit) && length(submit) == 1) {
    submit_label <- submit
  } else {
    stop("'submit' must be TRUE or a character string", call. = FALSE)
  }

  # Resolve reset label
  if (is.null(reset)) {
    reset_label <- NULL
  } else if (isTRUE(reset)) {
    reset_label <- "Clear form"
  } else if (is.character(reset) && length(reset) == 1) {
    reset_label <- reset
  } else {
    stop("'reset' must be NULL, TRUE, or a character string", call. = FALSE)
  }

  validate_string(submit_icon, "submit_icon", allow_null = TRUE)
  validate_choice(align, "align", choices = c("left", "right", "center"))

  structure(
    list(
      submit_label = submit_label,
      reset_label = reset_label,
      submit_icon = submit_icon,
      align = align
    ),
    class = c("phs_form_actions", "phs_descriptor")
  )
}


# ==============================================================================
# phs_action (declarative submission descriptor)
# ==============================================================================

#' Declarative submission action (in development)
#'
#' @description
#' Describes what happens on form submission without writing server code.
#' The framework handles API calls, success/error feedback, and navigation.
#'
#' @param api_call Named list or \code{NULL}. API call specification with
#'   \code{method} (e.g., \code{"POST"}) and \code{endpoint} (e.g.,
#'   \code{"/products"}). Form values are sent as the request body.
#' @param on_success Named list, function, or \code{NULL}. Success handler.
#'   As a list: \code{list(type = "toast", message = "Saved!")}.
#' @param on_error Named list, function, or \code{NULL}. Error handler.
#'   \code{"inline"} maps API validation errors to form fields.
#' @param navigate Character or \code{NULL}. Page or URL to navigate to
#'   after successful submission. Supports template variables:
#'   \code{"/products/\{id\}"} where \code{id} comes from the API response.
#'
#' @return A \code{phs_action} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_action(
#'   api_call = list(method = "POST", endpoint = "/products"),
#'   on_success = list(type = "toast", message = "Product registered!"),
#'   on_error = "inline",
#'   navigate = "/products/{id}"
#' )
#' }
#'
#' @family forms
#' @keywords internal
phs_action <- function(api_call = NULL, on_success = NULL,
                       on_error = NULL, navigate = NULL) {
  if (!is.null(api_call)) {
    validate_list(api_call, "api_call", required_names = c("method", "endpoint"))
  }
  validate_string(navigate, "navigate", allow_null = TRUE)

  structure(
    list(
      api_call = api_call,
      on_success = on_success,
      on_error = on_error,
      navigate = navigate
    ),
    class = c("phs_action", "phs_descriptor")
  )
}


# ==============================================================================
# phs_composite_input
# ==============================================================================

#' Composite input
#'
#' @description
#' A grouped descriptor that renders multiple input sub-fields as a single
#' visual unit (a labelled fieldset). Values are collected as a named list
#' keyed by the composite id. Children must be core input descriptors
#' (\code{phs_input_*}).
#'
#' @param label Character. Group label displayed above the sub-fields.
#' @param ... \code{phs_input_*} descriptors for the sub-fields.
#' @param id Character or \code{NULL}. Composite id. Auto-generated from
#'   \code{label} when \code{NULL}.
#' @param layout Character. Sub-field layout: \code{"rows"} (vertical stack -
#'   each child becomes a row) or \code{"columns"} (side-by-side - each
#'   child becomes a column). Default: \code{"columns"}.
#' @param columns Integer (1-4). Number of columns when \code{layout =
#'   "columns"}. Default: \code{2L}.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules}. Composite-level
#'   (cross-field) validation.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_composite_input} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_composite_input("Refresh schedule",
#'   phs_input_select("Frequency",
#'     choices = c("Daily", "Weekly", "Monthly")
#'   ),
#'   phs_input_select("Day",
#'     choices = c("Monday", "Tuesday", "Wednesday")
#'   ),
#'   phs_input_text("Time", placeholder = "HH:MM"),
#'   layout = "columns", columns = 3
#' )
#' }
#'
#' @inheritSection form-descriptors Lifecycle
#' @family inputs
#' @export
phs_composite_input <- function(label, ..., id = NULL, layout = "columns",
                                columns = 2L, rules = NULL,
                                visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_choice(layout, "layout", choices = c("rows", "columns"))
  validate_numeric(columns, "columns", min = 1, max = 4)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  children <- list(...)
  for (i in seq_along(children)) {
    if (!inherits(children[[i]], "phs_input")) {
      stop(
        sprintf(
          "All children of phs_composite_input must be phs_input descriptors, but child %d is '%s'",
          i, paste(class(children[[i]]), collapse = "/")
        ),
        call. = FALSE
      )
    }
  }

  structure(
    list(
      id = id,
      label = label,
      children = children,
      layout = layout,
      columns = as.integer(columns),
      rules = rules,
      visible_when = visible_when,
      input_type = "composite"
    ),
    class = c("phs_composite_input", "phs_input")
  )
}
