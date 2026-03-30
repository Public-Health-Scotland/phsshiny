#' Form Input Descriptors
#'
#' @description
#' Declarative form input descriptors for the phsshiny form system. These
#' follow the same descriptor pattern as content descriptors: inert S3 objects
#' (plain lists with a class) that carry no Shiny dependencies.
#'
#' All form inputs inherit from the \code{phs_form_input} base class and
#' support declarative validation via the \code{rules} parameter.
#'
#' @section Input Types:
#' \itemize{
#'   \item \strong{phs_text_input} -- Single-line text
#'   \item \strong{phs_textarea_input} -- Multi-line text with character count
#'   \item \strong{phs_select_input} -- Dropdown (single or multi-select)
#'   \item \strong{phs_checkbox_input} -- Single checkbox or checkbox group
#'   \item \strong{phs_date_input} -- Date picker
#'   \item \strong{phs_number_input} -- Numeric input with min/max/step
#'   \item \strong{phs_tree_select} -- Hierarchical multi-select
#'   \item \strong{phs_composite_input} -- Grouped sub-fields as one unit
#' }
#'
#' @section Validation:
#' All inputs accept a \code{rules} parameter — a list of validation rule
#' descriptors created by \code{\link{required}()}, \code{\link{max_length}()},
#' etc. Rules are evaluated both client-side (progressive enhancement) and
#' server-side (authoritative).
#'
#' @section Conditional Visibility:
#' Inputs can be conditionally shown/hidden based on other field values using
#' the \code{visible_when} parameter. This accepts a function that receives
#' all form values and returns \code{TRUE} to show or \code{FALSE} to hide.
#'
#' @name form-inputs
#' @keywords internal
NULL


# - Helpers ----

#' Validate form input rules parameter
#' @keywords internal
validate_rules <- function(rules, arg_name = "rules") {
  if (is.null(rules)) return(invisible(NULL))
  if (!is.list(rules)) {
    stop(sprintf("'%s' must be a list of validation rules", arg_name), call. = FALSE)
  }
  for (i in seq_along(rules)) {
    if (!inherits(rules[[i]], "phs_form_rule")) {
      stop(
        sprintf("'%s[[%d]]' must be a validation rule (created by required(), max_length(), etc.)", arg_name, i),
        call. = FALSE
      )
    }
  }
  invisible(rules)
}

#' Generate Month-Year Choices
#'
#' @description
#' Creates a named character vector of month-year choices for use with
#' \code{\link{phs_select_input}}. Labels are human-readable (e.g.,
#' "January 2024") and values are ISO-style \code{"YYYY-MM"} strings.
#'
#' @param from Character or Date. Start month (e.g., \code{"2020-01"} or
#'   \code{"2020-01-01"}).
#' @param to Character or Date. End month (e.g., \code{"2024-12"} or
#'   \code{"2024-12-31"}). Defaults to the current month.
#' @param reverse Logical. If \code{TRUE}, most recent month first.
#'   Default: \code{FALSE}.
#'
#' @return A named character vector suitable for the \code{choices} parameter
#'   of \code{phs_select_input}.
#'
#' @examples
#' \dontrun{
#' phs_select_input("Month",
#'   choices = month_year_choices("2023-01", "2024-12"),
#'   rules = list(required())
#' )
#' }
#'
#' @export
month_year_choices <- function(from, to = NULL, reverse = FALSE) {
  from_date <- as.Date(paste0(substr(as.character(from), 1, 7), "-01"))
  if (is.null(to)) {
    to_date <- as.Date(paste0(format(Sys.Date(), "%Y-%m"), "-01"))
  } else {
    to_date <- as.Date(paste0(substr(as.character(to), 1, 7), "-01"))
  }

  dates <- seq.Date(from_date, to_date, by = "month")
  labels <- format(dates, "%B %Y")
  values <- format(dates, "%Y-%m")

  choices <- stats::setNames(values, labels)
  if (reverse) rev(choices) else choices
}


#' Generate Quarter Choices
#'
#' @description
#' Creates a named character vector of financial or calendar quarter
#' choices for use with \code{\link{phs_select_input}}.
#'
#' @param from Character or Date. Start quarter (e.g., \code{"2020-Q1"} or
#'   \code{"2020-01"}).
#' @param to Character or Date. End quarter (e.g., \code{"2024-Q4"} or
#'   \code{"2024-12"}). Defaults to the current quarter.
#' @param financial Logical. If \code{TRUE}, uses Scottish financial year
#'   quarters (Q1 = Apr-Jun). Default: \code{FALSE} (calendar quarters).
#' @param reverse Logical. If \code{TRUE}, most recent quarter first.
#'   Default: \code{FALSE}.
#'
#' @return A named character vector suitable for the \code{choices} parameter
#'   of \code{phs_select_input}.
#'
#' @examples
#' \dontrun{
#' # Calendar quarters
#' phs_select_input("Quarter",
#'   choices = quarter_choices("2023-Q1", "2024-Q4")
#' )
#'
#' # Financial year quarters (Apr start)
#' phs_select_input("Financial Quarter",
#'   choices = quarter_choices("2023-Q1", "2024-Q4", financial = TRUE)
#' )
#' }
#'
#' @export
quarter_choices <- function(from, to = NULL, financial = FALSE,
                            reverse = FALSE) {
  parse_quarter <- function(x) {
    x <- as.character(x)
    if (grepl("Q", x, ignore.case = TRUE)) {
      parts <- strsplit(x, "-?[Qq]")[[1]]
      year <- as.integer(parts[1])
      q <- as.integer(parts[2])
    } else {
      d <- as.Date(paste0(substr(x, 1, 7), "-01"))
      year <- as.integer(format(d, "%Y"))
      month <- as.integer(format(d, "%m"))
      if (financial) {
        # Scottish FY: Apr=Q1, Jul=Q2, Oct=Q3, Jan=Q4
        q <- ((month - 4L) %% 12L) %/% 3L + 1L
        if (month < 4L) year <- year - 1L
      } else {
        q <- (month - 1L) %/% 3L + 1L
      }
    }
    list(year = year, quarter = q)
  }

  from_q <- parse_quarter(from)
  if (is.null(to)) {
    to_q <- parse_quarter(Sys.Date())
  } else {
    to_q <- parse_quarter(to)
  }

  # Generate sequence
  results <- character(0)
  labels <- character(0)
  y <- from_q$year
  q <- from_q$quarter

  month_names <- if (financial) {
    list("Apr - Jun", "Jul - Sep", "Oct - Dec", "Jan - Mar")
  } else {
    list("Jan - Mar", "Apr - Jun", "Jul - Sep", "Oct - Dec")
  }

  while (y < to_q$year || (y == to_q$year && q <= to_q$quarter)) {
    value <- paste0(y, "-Q", q)
    label <- paste0(y, " Q", q, " (", month_names[[q]], ")")
    results <- c(results, value)
    labels <- c(labels, label)

    q <- q + 1L
    if (q > 4L) {
      q <- 1L
      y <- y + 1L
    }
  }

  choices <- stats::setNames(results, labels)
  if (reverse) rev(choices) else choices
}


# - Main functions ----

#' Text Input
#'
#' @description
#' Creates a single-line text input descriptor.
#'
#' @param label Character. Input label displayed to users.
#' @param id Character or \code{NULL}. Input ID (unique within the form).
#'   Auto-generated from \code{label} if \code{NULL}.
#' @param placeholder Character or \code{NULL}. Placeholder text.
#' @param value Character. Default value. Default: \code{""}.
#' @param rules List of validation rules or \code{NULL}. Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text shown below the input.
#' @param width Character or \code{NULL}. CSS width (e.g., \code{"50\%"}).
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_text_input} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_text_input("Product Title",
#'   placeholder = "Enter a descriptive name",
#'   rules = list(required(), max_length(200)),
#'   help_text = "A clear name for your product"
#' )
#'
#' # Explicit ID
#' phs_text_input("Product Title", id = "title")
#' }
#'
#' @export
phs_text_input <- function(label, id = NULL, placeholder = NULL, value = "",
                           rules = NULL, help_text = NULL,
                           width = NULL, visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  validate_rules(rules)

  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id = id,
      label = label,
      placeholder = placeholder,
      value = value,
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "text"
    ),
    class = c("phs_text_input", "phs_form_input")
  )
}


#' Textarea Input
#'
#' @description
#' Creates a multi-line text input descriptor with optional character count.
#'
#' @param label Character. Input label displayed to users.
#' @param id Character or \code{NULL}. Input ID (unique within the form).
#'   Auto-generated from \code{label} if \code{NULL}.
#' @param placeholder Character or \code{NULL}. Placeholder text.
#' @param value Character. Default value. Default: \code{""}.
#' @param rows Integer. Number of visible rows. Default: \code{4}.
#' @param rules List of validation rules or \code{NULL}. Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text shown below the input.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_textarea_input} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_textarea_input("Description",
#'   rows = 6,
#'   rules = list(required(), max_length(500)),
#'   help_text = "What does this product do and who is it for?"
#' )
#' }
#'
#' @export
phs_textarea_input <- function(label, id = NULL, placeholder = NULL, value = "",
                               rows = 4L, rules = NULL, help_text = NULL,
                               visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_numeric(rows, "rows", min = 1)
  validate_rules(rules)

  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id = id,
      label = label,
      placeholder = placeholder,
      value = value,
      rows = as.integer(rows),
      rules = rules,
      help_text = help_text,
      visible_when = visible_when,
      input_type = "textarea"
    ),
    class = c("phs_textarea_input", "phs_form_input")
  )
}


#' Select Input
#'
#' @description
#' Creates a dropdown select input descriptor. Supports single or
#' multiple selection.
#'
#' @param label Character. Input label displayed to users.
#' @param choices Character vector or named character vector. Options.
#'   If named, names are shown to users and values are stored.
#' @param id Character or \code{NULL}. Input ID (unique within the form).
#'   Auto-generated from \code{label} if \code{NULL}.
#' @param selected Character or \code{NULL}. Default selection(s).
#' @param multiple Logical. Allow multiple selections? Default: \code{FALSE}.
#' @param rules List of validation rules or \code{NULL}. Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text shown below the input.
#' @param placeholder Character. Placeholder text when no selection.
#'   Default: \code{"Select..."}.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_select_input} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_select_input("Product Type",
#'   choices = c("Dashboard" = "dashboard", "Report" = "report", "API" = "api"),
#'   rules = list(required())
#' )
#'
#' # Multi-select
#' phs_select_input("Health Topics",
#'   choices = c("Mental Health", "Cancer", "Heart Disease"),
#'   multiple = TRUE,
#'   rules = list(required())
#' )
#' }
#'
#' @export
phs_select_input <- function(label, choices, id = NULL, selected = NULL,
                             multiple = FALSE, rules = NULL,
                             help_text = NULL, placeholder = "Select...",
                             visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(multiple, "multiple")
  validate_string(placeholder, "placeholder")
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_rules(rules)

  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id = id,
      label = label,
      choices = choices,
      selected = selected,
      multiple = multiple,
      rules = rules,
      help_text = help_text,
      placeholder = placeholder,
      visible_when = visible_when,
      input_type = "select"
    ),
    class = c("phs_select_input", "phs_form_input")
  )
}


#' Checkbox Input
#'
#' @description
#' Creates a checkbox input descriptor. When \code{choices} is \code{NULL},
#' renders as a single checkbox (TRUE/FALSE). When \code{choices} is provided,
#' renders as a checkbox group with multiple options.
#'
#' @param label Character. Input label displayed to users.
#' @param id Character or \code{NULL}. Input ID (unique within the form).
#'   Auto-generated from \code{label} if \code{NULL}.
#' @param choices Character vector or \code{NULL}. If \code{NULL}, a single
#'   checkbox. If provided, a checkbox group.
#' @param selected Character vector, logical, or \code{NULL}. Default.
#'   For single checkbox: logical (default \code{FALSE}).
#'   For group: character vector of pre-selected choices.
#' @param inline Logical. Display checkboxes inline? Default: \code{FALSE}.
#' @param rules List of validation rules or \code{NULL}. Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text shown below the input.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_checkbox_input} descriptor.
#'
#' @examples
#' \dontrun{
#' # Single checkbox
#' phs_checkbox_input("I agree to the terms", selected = FALSE)
#'
#' # Checkbox group
#' phs_checkbox_input("Deployment Platforms",
#'   choices = c("Connect", "shinyapps.io", "Self-hosted"),
#'   selected = "Connect"
#' )
#' }
#'
#' @export
phs_checkbox_input <- function(label, id = NULL, choices = NULL,
                               selected = NULL, inline = FALSE, rules = NULL,
                               help_text = NULL, visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(inline, "inline")
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_rules(rules)

  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  # Default selected for single checkbox

  if (is.null(choices) && is.null(selected)) {
    selected <- FALSE
  }

  structure(
    list(
      id = id,
      label = label,
      choices = choices,
      selected = selected,
      inline = inline,
      rules = rules,
      help_text = help_text,
      visible_when = visible_when,
      input_type = if (is.null(choices)) "checkbox" else "checkbox_group"
    ),
    class = c("phs_checkbox_input", "phs_form_input")
  )
}


#' Date Input
#'
#' @description
#' Creates a date picker input descriptor.
#'
#' @param label Character. Input label displayed to users.
#' @param id Character or \code{NULL}. Input ID (unique within the form).
#'   Auto-generated from \code{label} if \code{NULL}.
#' @param value Date, character, or \code{NULL}. Default date.
#' @param min Date, character, or \code{NULL}. Minimum selectable date.
#' @param max Date, character, or \code{NULL}. Maximum selectable date.
#' @param rules List of validation rules or \code{NULL}. Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text shown below the input.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_date_input} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_date_input("Start Date",
#'   min = "2020-01-01", max = "2025-12-31",
#'   rules = list(required())
#' )
#' }
#'
#' @export
phs_date_input <- function(label, id = NULL, value = NULL, min = NULL,
                           max = NULL, rules = NULL, help_text = NULL,
                           visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_rules(rules)

  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  # Coerce dates
  if (!is.null(value)) value <- as.Date(value)
  if (!is.null(min)) min <- as.Date(min)
  if (!is.null(max)) max <- as.Date(max)

  structure(
    list(
      id = id,
      label = label,
      value = value,
      min = min,
      max = max,
      rules = rules,
      help_text = help_text,
      visible_when = visible_when,
      input_type = "date"
    ),
    class = c("phs_date_input", "phs_form_input")
  )
}


#' Number Input
#'
#' @description
#' Creates a numeric input descriptor with optional min, max, and step.
#'
#' @param label Character. Input label displayed to users.
#' @param id Character or \code{NULL}. Input ID (unique within the form).
#'   Auto-generated from \code{label} if \code{NULL}.
#' @param value Numeric or \code{NULL}. Default value.
#' @param min Numeric or \code{NULL}. Minimum value.
#' @param max Numeric or \code{NULL}. Maximum value.
#' @param step Numeric. Step increment. Default: \code{1}.
#' @param rules List of validation rules or \code{NULL}. Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text shown below the input.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_number_input} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_number_input("Age",
#'   min = 0, max = 120, step = 1,
#'   rules = list(required(), min_value(0), max_value(120))
#' )
#' }
#'
#' @export
phs_number_input <- function(label, id = NULL, value = NULL, min = NULL,
                             max = NULL, step = 1, rules = NULL,
                             help_text = NULL, visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  if (!is.function(value)) validate_numeric(value, "value", allow_null = TRUE)
  validate_numeric(min, "min", allow_null = TRUE)
  validate_numeric(max, "max", allow_null = TRUE)
  validate_numeric(step, "step", min = 0)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_rules(rules)

  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id = id,
      label = label,
      value = value,
      min = min,
      max = max,
      step = step,
      rules = rules,
      help_text = help_text,
      visible_when = visible_when,
      input_type = "number"
    ),
    class = c("phs_number_input", "phs_form_input")
  )
}


#' Tree Select Input
#'
#' @description
#' Creates a hierarchical multi-select input descriptor. Renders as an
#' expandable tree structure with checkboxes. Parent-child selection
#' propagation is handled automatically.
#'
#' @param label Character. Input label displayed to users.
#' @param tree Named nested list. Hierarchical structure where names are
#'   labels and leaf values are stored values. See examples.
#' @param id Character or \code{NULL}. Input ID (unique within the form).
#'   Auto-generated from \code{label} if \code{NULL}.
#' @param selected Character vector or \code{NULL}. Pre-selected leaf values.
#' @param rules List of validation rules or \code{NULL}. Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text shown below the input.
#' @param search Logical. Enable search filtering? Default: \code{TRUE}.
#' @param expand_level Integer. How many levels to expand by default.
#'   Default: \code{1}.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_tree_select} descriptor.
#'
#' @examples
#' \dontrun{
#' health_topics <- list(
#'   "Mental Health" = list(
#'     "Anxiety" = "anxiety",
#'     "Depression" = "depression",
#'     "PTSD" = "ptsd"
#'   ),
#'   "Cancer" = list(
#'     "Breast Cancer" = "breast_cancer",
#'     "Lung Cancer" = "lung_cancer"
#'   ),
#'   "Cardiovascular" = list(
#'     "Heart Disease" = "heart_disease",
#'     "Stroke" = "stroke"
#'   )
#' )
#'
#' phs_tree_select("Health Topics",
#'   tree = health_topics,
#'   selected = c("anxiety", "depression"),
#'   rules = list(required())
#' )
#' }
#'
#' @export
phs_tree_select <- function(label, tree, id = NULL, selected = NULL,
                            rules = NULL, help_text = NULL,
                            search = TRUE, expand_level = 1L,
                            visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_list(tree, "tree")
  validate_logical(search, "search")
  validate_numeric(expand_level, "expand_level", min = 0)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_rules(rules)

  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id = id,
      label = label,
      tree = tree,
      selected = selected,
      rules = rules,
      help_text = help_text,
      search = search,
      expand_level = as.integer(expand_level),
      visible_when = visible_when,
      input_type = "tree_select"
    ),
    class = c("phs_tree_select", "phs_form_input")
  )
}


#' Composite Input
#'
#' @description
#' Creates a grouped input descriptor that renders multiple sub-fields as a
#' single visual unit. Values are stored as a named list under the composite
#' input's ID.
#'
#' @param label Character. Group label displayed above the sub-fields.
#' @param ... \code{phs_form_input} descriptors for the sub-fields.
#' @param id Character or \code{NULL}. Input ID (unique within the form).
#'   Auto-generated from \code{label} if \code{NULL}.
#' @param layout Character. Layout for sub-fields: \code{"flow"} (vertical)
#'   or \code{"columns"} (side-by-side). Default: \code{"columns"}.
#' @param columns Integer. Number of columns when \code{layout = "columns"}.
#'   Default: \code{2}.
#' @param rules List of validation rules or \code{NULL}. Composite-level
#'   validation (cross-field within the group). Default: \code{NULL}.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_composite_input} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_composite_input("Data Refresh Schedule",
#'   phs_select_input("Frequency",
#'     choices = c("Daily", "Weekly", "Monthly")),
#'   phs_select_input("Day",
#'     choices = c("Monday", "Tuesday", "Wednesday", "Thursday", "Friday")),
#'   phs_text_input("Time", placeholder = "HH:MM"),
#'   layout = "columns", columns = 3
#' )
#' }
#'
#' @export
phs_composite_input <- function(label, ..., id = NULL, layout = "columns",
                                columns = 2L, rules = NULL,
                                visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_choice(layout, "layout", choices = c("flow", "columns"))
  validate_numeric(columns, "columns", min = 1, max = 4)
  validate_rules(rules)

  children <- list(...)
  for (i in seq_along(children)) {
    if (!inherits(children[[i]], "phs_form_input")) {
      stop(
        sprintf("All children of phs_composite_input must be phs_form_input descriptors, but child %d is '%s'",
                i, paste(class(children[[i]]), collapse = "/")),
        call. = FALSE
      )
    }
  }

  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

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
    class = c("phs_composite_input", "phs_form_input")
  )
}
