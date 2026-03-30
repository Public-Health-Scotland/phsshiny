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
#'   \item \strong{Declarative}: \code{on_submit = phs_action(...)} — no server
#'     code needed; the framework handles API calls, toasts, and navigation.
#'   \item \strong{Callback}: \code{on_submit = function(values, action) \{ ... \}}
#'     - provides full control for complex submission logic.
#' }
#'
#' @section Multi-step forms:
#' When the component includes \code{phs_form_step()} descriptors, the form
#' renders as a multi-step wizard with step indicator, next/previous navigation,
#' and per-step validation.
#'
#' @name form-descriptors
#' @keywords internal
NULL


# ==============================================================================
# phs_form
# ==============================================================================

#' Create a Form Descriptor
#'
#' @description
#' Defines a form container with inputs, validation, and submission handling.
#' Forms are content-level descriptors that can be placed inside
#' \code{phs_section()} or \code{phs_page()}.
#'
#' @param id Character. Unique form identifier.
#' @param ... Form children: \code{phs_form_input} descriptors,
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
#'
#' @return An object of class \code{c("phs_form", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' # Simple form with callback submission
#' phs_form(
#'   id = "register",
#'   phs_text_input("Product Title",
#'     rules = list(required(), max_length(200))),
#'   phs_select_input("Product Type",
#'     choices = c("Dashboard", "Report", "API")),
#'   phs_textarea_input("Description",
#'     rules = list(required(), max_length(500))),
#'   phs_form_actions(submit = "Register"),
#'   on_submit = function(values, action) {
#'     api$post("/products", body = values)
#'   }
#' )
#'
#' # Dynamic field value (function called on form load)
#' phs_form(
#'   id = "edit",
#'   phs_text_input("Title",
#'     value = function(session) get_product_title(session)),
#'   on_submit = function(values, action) { ... }
#' )
#'
#' # Multi-step form
#' phs_form(
#'   id = "register",
#'   phs_form_step("Type",
#'     phs_select_input("Product Type",
#'       choices = c("Dashboard", "Report"))
#'   ),
#'   phs_form_step("Details",
#'     phs_text_input("Title", rules = list(required())),
#'     phs_textarea_input("Description")
#'   ),
#'   on_submit = function(values, action) { ... }
#' )
#' }
#'
#' @export
phs_form <- function(id, ..., on_submit = NULL, validation = NULL,
                     auto_save = FALSE, title = NULL,
                     description = NULL) {
  validate_string(id, "id")
  validate_string(title, "title", allow_null = TRUE)
  validate_string(description, "description", allow_null = TRUE)
  validate_logical(auto_save, "auto_save")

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

  # Collect children
  children <- list(...)

  # Validate children are form-compatible descriptors
  valid_classes <- c("phs_form_input", "phs_form_section",
                     "phs_form_step", "phs_form_actions")
  for (i in seq_along(children)) {
    child <- children[[i]]
    is_valid <- any(vapply(valid_classes, function(cls) inherits(child, cls), logical(1)))
    if (!is_valid) {
      stop(
        sprintf(
          "phs_form() child %d must be a form input, phs_form_section, phs_form_step, or phs_form_actions. Got: '%s'",
          i, paste(class(child), collapse = "/")
        ),
        call. = FALSE
      )
    }
  }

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
      description = description
    ),
    class = c("phs_form", "phs_content")
  )
}


# ==============================================================================
# phs_form_section
# ==============================================================================

#' Form Section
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
#'   phs_text_input("email", "Email", rules = list(required(), email())),
#'   phs_text_input("phone", "Phone"),
#'   description = "Who should we contact about this?"
#' )
#' }
#'
#' @export
phs_form_section <- function(title, ..., description = NULL) {
  validate_string(title, "title")
  validate_string(description, "description", allow_null = TRUE)

  structure(
    list(
      title = title,
      children = list(...),
      description = description
    ),
    class = c("phs_form_section", "phs_descriptor")
  )
}


# ==============================================================================
# phs_form_step
# ==============================================================================

#' Form Step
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
#' @export
phs_form_step <- function(title, ..., description = NULL, icon = NULL) {
  validate_string(title, "title")
  validate_string(description, "description", allow_null = TRUE)
  validate_string(icon, "icon", allow_null = TRUE)

  structure(
    list(
      title = title,
      children = list(...),
      description = description,
      icon = icon
    ),
    class = c("phs_form_step", "phs_descriptor")
  )
}
