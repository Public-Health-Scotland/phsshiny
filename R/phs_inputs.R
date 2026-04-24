#' Core Input Descriptors
#'
#' @description
#' Declarative descriptors for the core input primitives shared by the form
#' and filter systems. These are inert S3 objects (plain lists with a class)
#' carrying no Shiny dependencies.
#'
#' Core inputs intentionally expose only the essentials needed to render an
#' accessible, labelled input control:
#' \itemize{
#'   \item label, id, value/selected, choices, min/max/step, help_text
#'   \item optional custom CSS width
#' }
#'
#' Form-specific concerns (validation rules, conditional visibility,
#' character counts, error summary wiring) live on top of core inputs in
#' \code{phs_form_*_input()} wrappers. Filter-specific concerns (column
#' binding, default-state detection, chip summaries) live on top of core
#' inputs in \code{phs_filter_*()} wrappers.
#'
#' @section Input Types:
#' \itemize{
#'   \item \strong{phs_input_text} -- Single-line text
#'   \item \strong{phs_input_textarea} -- Multi-line text
#'   \item \strong{phs_input_number} -- Numeric scalar
#'   \item \strong{phs_input_checkbox} -- Single checkbox (boolean)
#'   \item \strong{phs_input_checkbox_group} -- Multiple checkboxes
#'   \item \strong{phs_input_select} -- Dropdown, single or multi
#'   \item \strong{phs_input_date} -- Single date picker
#'   \item \strong{phs_input_date_range} -- Two-date range picker
#'   \item \strong{phs_input_range} -- Numeric range slider (two handles)
#' }
#'
#' @name core-inputs
#' @keywords internal
NULL


# - Main functions ----

#' Core text input descriptor
#'
#' @description
#' Creates a single-line text input descriptor. The primitive wrapped by
#' form and filter constructors that need a text field.
#'
#' @param label Character. Input label shown to users.
#' @param id Character or \code{NULL}. Input id (unique within its panel).
#'   Auto-generated from \code{label} when \code{NULL}.
#' @param value Character. Default value. Default: \code{""}.
#' @param placeholder Character or \code{NULL}. Placeholder text.
#' @param help_text Character or \code{NULL}. Help text rendered below the
#'   label, linked via \code{aria-describedby}.
#' @param width Character or \code{NULL}. CSS width override. Default:
#'   \code{NULL} (\code{100\%}).
#'
#' @return A \code{phs_input_text} descriptor.
#' @keywords internal
phs_input_text <- function(label, id = NULL, value = "", placeholder = NULL,
                           help_text = NULL, width = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)

  structure(
    list(
      id = id,
      label = label,
      value = value,
      placeholder = placeholder,
      help_text = help_text,
      width = width,
      input_type = "text"
    ),
    class = c("phs_input_text", "phs_input")
  )
}


#' Core textarea input descriptor
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Character. Default value.
#' @param placeholder Character or \code{NULL}. Placeholder text.
#' @param rows Integer. Visible rows. Default: \code{4L}.
#' @param help_text Character or \code{NULL}. Help text.
#'
#' @return A \code{phs_input_textarea} descriptor.
#' @keywords internal
phs_input_textarea <- function(label, id = NULL, value = "",
                               placeholder = NULL, rows = 4L,
                               help_text = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_numeric(rows, "rows", min = 1)

  structure(
    list(
      id = id,
      label = label,
      value = value,
      placeholder = placeholder,
      rows = as.integer(rows),
      help_text = help_text,
      input_type = "textarea"
    ),
    class = c("phs_input_textarea", "phs_input")
  )
}


#' Core numeric input descriptor
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Numeric or \code{NULL}. Default value.
#' @param min Numeric or \code{NULL}. Minimum.
#' @param max Numeric or \code{NULL}. Maximum.
#' @param step Numeric. Step increment. Default: \code{1}.
#' @param help_text Character or \code{NULL}. Help text.
#'
#' @return A \code{phs_input_number} descriptor.
#' @keywords internal
phs_input_number <- function(label, id = NULL, value = NULL, min = NULL,
                             max = NULL, step = 1, help_text = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_numeric(value, "value", allow_null = TRUE)
  validate_numeric(min, "min", allow_null = TRUE)
  validate_numeric(max, "max", allow_null = TRUE)
  validate_numeric(step, "step", min = 0)
  validate_string(help_text, "help_text", allow_null = TRUE)

  structure(
    list(
      id = id,
      label = label,
      value = value,
      min = min,
      max = max,
      step = step,
      help_text = help_text,
      input_type = "number"
    ),
    class = c("phs_input_number", "phs_input")
  )
}


#' Core single checkbox descriptor
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Logical. Default state. Default: \code{FALSE}.
#' @param help_text Character or \code{NULL}. Help text.
#'
#' @return A \code{phs_input_checkbox} descriptor.
#' @keywords internal
phs_input_checkbox <- function(label, id = NULL, value = FALSE,
                               help_text = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(value, "value")
  validate_string(help_text, "help_text", allow_null = TRUE)

  structure(
    list(
      id = id,
      label = label,
      value = value,
      help_text = help_text,
      input_type = "checkbox"
    ),
    class = c("phs_input_checkbox", "phs_input")
  )
}


#' Core checkbox group descriptor
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param choices Character vector or named list. Options. Names are shown
#'   as labels; values are stored.
#' @param selected Character vector or \code{NULL}. Pre-selected choices.
#'   Default: all choices selected (matches filter default-state semantics).
#' @param inline Logical. Render horizontally when \code{TRUE}.
#'   Default: \code{FALSE}.
#' @param show_select_all Logical. Render "Select all" / "Deselect all"
#'   buttons. Default: \code{FALSE}.
#' @param help_text Character or \code{NULL}. Help text.
#'
#' @return A \code{phs_input_checkbox_group} descriptor.
#' @keywords internal
phs_input_checkbox_group <- function(label, id = NULL, choices = NULL,
                                     selected = NULL, inline = FALSE,
                                     show_select_all = FALSE,
                                     help_text = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(inline, "inline")
  validate_logical(show_select_all, "show_select_all")
  validate_string(help_text, "help_text", allow_null = TRUE)

  if (!is.null(choices) && !is.character(choices) && !is.list(choices)) {
    stop("'choices' must be a character vector, a named list, or NULL",
         call. = FALSE)
  }

  structure(
    list(
      id = id,
      label = label,
      choices = choices,
      selected = selected,
      inline = inline,
      show_select_all = show_select_all,
      help_text = help_text,
      input_type = "checkbox_group"
    ),
    class = c("phs_input_checkbox_group", "phs_input")
  )
}


#' Core select (dropdown) descriptor
#'
#' @description
#' Flat selectize dropdown supporting single or multi selection. For
#' hierarchical / tree-style selects, use the form-specific
#' \code{phs_select_input()} which layers a tree UI on top.
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param choices Character vector or named list.
#' @param selected Character vector or \code{NULL}. Pre-selected values.
#' @param multiple Logical. Allow multiple selection. Default: \code{FALSE}.
#' @param placeholder Character or \code{NULL}. Placeholder shown when nothing
#'   is selected.
#' @param all_option Character or \code{NULL}. Label for a synthetic
#'   "select all" sentinel shown at the top of the dropdown (multi only).
#'   When selected, consumers interpret it as "no filter applied".
#' @param help_text Character or \code{NULL}. Help text.
#'
#' @return A \code{phs_input_select} descriptor.
#' @keywords internal
phs_input_select <- function(label, id = NULL, choices = NULL, selected = NULL,
                             multiple = FALSE, placeholder = NULL,
                             all_option = NULL, help_text = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(multiple, "multiple")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(all_option, "all_option", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)

  if (!is.null(choices) && !is.character(choices) && !is.list(choices)) {
    stop("'choices' must be a character vector, a named list, or NULL",
         call. = FALSE)
  }

  if (!is.null(all_option) && !multiple) {
    stop("'all_option' is only meaningful when multiple = TRUE", call. = FALSE)
  }

  structure(
    list(
      id = id,
      label = label,
      choices = choices,
      selected = selected,
      multiple = multiple,
      placeholder = placeholder,
      all_option = all_option,
      help_text = help_text,
      input_type = "select"
    ),
    class = c("phs_input_select", "phs_input")
  )
}


#' Core single date descriptor
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Date, character, or \code{NULL}. Default date.
#' @param min Date, character, or \code{NULL}. Earliest selectable date.
#' @param max Date, character, or \code{NULL}. Latest selectable date.
#' @param help_text Character or \code{NULL}. Help text.
#'
#' @return A \code{phs_input_date} descriptor.
#' @keywords internal
phs_input_date <- function(label, id = NULL, value = NULL, min = NULL,
                           max = NULL, help_text = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(help_text, "help_text", allow_null = TRUE)

  if (!is.null(value)) value <- as.Date(value)
  if (!is.null(min))   min   <- as.Date(min)
  if (!is.null(max))   max   <- as.Date(max)

  structure(
    list(
      id = id,
      label = label,
      value = value,
      min = min,
      max = max,
      help_text = help_text,
      input_type = "date"
    ),
    class = c("phs_input_date", "phs_input")
  )
}


#' Core date range descriptor
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param start Date, character, or \code{NULL}. Start of range.
#' @param end Date, character, or \code{NULL}. End of range.
#' @param min Date, character, or \code{NULL}. Earliest selectable.
#' @param max Date, character, or \code{NULL}. Latest selectable.
#' @param help_text Character or \code{NULL}. Help text.
#'
#' @return A \code{phs_input_date_range} descriptor.
#' @keywords internal
phs_input_date_range <- function(label, id = NULL, start = NULL, end = NULL,
                                 min = NULL, max = NULL, help_text = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(help_text, "help_text", allow_null = TRUE)

  if (!is.null(start)) start <- as.Date(start)
  if (!is.null(end))   end   <- as.Date(end)
  if (!is.null(min))   min   <- as.Date(min)
  if (!is.null(max))   max   <- as.Date(max)

  structure(
    list(
      id = id,
      label = label,
      start = start,
      end = end,
      min = min,
      max = max,
      help_text = help_text,
      input_type = "date_range"
    ),
    class = c("phs_input_date_range", "phs_input")
  )
}


#' Core numeric range slider descriptor
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Numeric of length 2. Default selection. Defaults to
#'   \code{c(min, max)} (filter "all" state).
#' @param min Numeric. Slider minimum.
#' @param max Numeric. Slider maximum.
#' @param step Numeric or \code{NULL}. Step increment. Default \code{NULL}
#'   (Shiny picks a sensible default).
#' @param help_text Character or \code{NULL}. Help text.
#'
#' @return A \code{phs_input_range} descriptor.
#' @keywords internal
phs_input_range <- function(label, id = NULL, value = NULL, min, max,
                            step = NULL, help_text = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_numeric(min, "min")
  validate_numeric(max, "max")
  if (!is.null(step)) validate_numeric(step, "step", min = 0)
  validate_string(help_text, "help_text", allow_null = TRUE)

  if (is.null(value)) value <- c(min, max)
  if (length(value) != 2L || !is.numeric(value)) {
    stop("'value' must be a numeric vector of length 2", call. = FALSE)
  }

  structure(
    list(
      id = id,
      label = label,
      value = value,
      min = min,
      max = max,
      step = step,
      help_text = help_text,
      input_type = "range"
    ),
    class = c("phs_input_range", "phs_input")
  )
}
