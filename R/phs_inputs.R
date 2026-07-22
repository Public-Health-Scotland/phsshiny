#' Core input descriptors
#'
#' @description
#' Declarative descriptors for the core input primitives. These are inert
#' S3 objects (plain lists with a class) that carry no Shiny dependencies
#' and double as the building blocks for \code{\link{phs_form}()} bodies
#' and filter/control panels.
#'
#' Every primitive accepts a uniform set of concerns:
#' \itemize{
#'   \item \strong{identity} - \code{label}, \code{id} (auto-generated from
#'         label when \code{NULL})
#'   \item \strong{value / choices} - type-appropriate initial state
#'   \item \strong{affordances} - \code{help_text}, \code{placeholder},
#'         \code{width} where applicable
#'   \item \strong{validation} - optional \code{rules} list, written as
#'         \code{rules = list(required = TRUE, max_length = 200)}. See
#'         \link{form_rules}. Rules drive client-side blur validation and a
#'         required-asterisk in the label.
#'   \item \strong{conditional visibility} - optional \code{visible_when}
#'         function. Receives the current form values and returns
#'         \code{TRUE}/\code{FALSE}.
#' }
#'
#' Filter-specific concerns (column binding, default-state detection, chip
#' summaries) live on top of core inputs in \code{phs_filter_*()} wrappers.
#'
#' @section Input types:
#' \itemize{
#'   \item \strong{phs_input_text} - Single-line text
#'   \item \strong{phs_input_textarea} - Multi-line text (with char counter
#'         when a \code{max_length} rule is present)
#'   \item \strong{phs_input_number} - Numeric scalar
#'   \item \strong{phs_input_checkbox} - Single checkbox (boolean)
#'   \item \strong{phs_input_checkbox_group} - Multiple checkboxes
#'   \item \strong{phs_input_select} - Dropdown (flat, grouped, or tree) with
#'         optional search box and \code{max_select} limit
#'   \item \strong{phs_input_date} - Single date picker
#'   \item \strong{phs_input_range_date} - Two-date range picker
#'   \item \strong{phs_input_range} - Numeric range slider (two handles)
#' }
#'
#' @name core-inputs
NULL


# - Main functions ----

#' Text input
#'
#' Creates a single-line text input descriptor.
#'
#' @param label Character. Input label shown to users.
#' @param id Character or \code{NULL}. Input id (unique within its panel).
#'   Auto-generated from \code{label} when \code{NULL}.
#' @param value Character. Default value. Default: \code{""}.
#' @param placeholder Character or \code{NULL}. Placeholder text.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text rendered below the
#'   label, linked via \code{aria-describedby}.
#' @param width Character or \code{NULL}. CSS width override (e.g.
#'   \code{"50\%"}). Default: \code{NULL} (\code{100\%}).
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'   Receives the current form values and returns \code{TRUE}/\code{FALSE}.
#'
#' @return A \code{phs_input_text} descriptor.
#' @family inputs
#' @export
phs_input_text <- function(label, id = NULL, value = "", placeholder = NULL,
                           rules = NULL, help_text = NULL, width = NULL,
                           visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id = id,
      label = label,
      value = value,
      placeholder = placeholder,
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "text"
    ),
    class = c("phs_input_text", "phs_input")
  )
}


#' Textarea input
#'
#' Creates a multi-line text input descriptor. If a \code{max_length} rule
#' is supplied, the materialised widget includes a live character counter.
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Character. Default value.
#' @param placeholder Character or \code{NULL}. Placeholder text.
#' @param rows Integer. Visible rows. Default: \code{4L}.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_textarea} descriptor.
#' @family inputs
#' @export
phs_input_textarea <- function(label, id = NULL, value = "",
                               placeholder = NULL, rows = 4L, rules = NULL,
                               help_text = NULL, width = NULL,
                               visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  validate_numeric(rows, "rows", min = 1)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id = id,
      label = label,
      value = value,
      placeholder = placeholder,
      rows = as.integer(rows),
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "textarea"
    ),
    class = c("phs_input_textarea", "phs_input")
  )
}


#' Numeric input
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Numeric or \code{NULL}. Default value.
#' @param min Numeric or \code{NULL}. Minimum.
#' @param max Numeric or \code{NULL}. Maximum.
#' @param step Numeric. Step increment. Default: \code{1}.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_number} descriptor.
#' @family inputs
#' @export
phs_input_number <- function(label, id = NULL, value = NULL, min = NULL,
                             max = NULL, step = 1, rules = NULL,
                             help_text = NULL, width = NULL,
                             visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  if (!is.function(value)) validate_numeric(value, "value", allow_null = TRUE)
  validate_numeric(min, "min", allow_null = TRUE)
  validate_numeric(max, "max", allow_null = TRUE)
  validate_numeric(step, "step", min = 0)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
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
      width = width,
      visible_when = visible_when,
      input_type = "number"
    ),
    class = c("phs_input_number", "phs_input")
  )
}


#' Single checkbox
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Logical. Default state. Default: \code{FALSE}.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_checkbox} descriptor.
#' @family inputs
#' @export
phs_input_checkbox <- function(label, id = NULL, value = FALSE, rules = NULL,
                               help_text = NULL, width = NULL,
                               visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(value, "value")
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id = id,
      label = label,
      value = value,
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "checkbox"
    ),
    class = c("phs_input_checkbox", "phs_input")
  )
}


#' Checkbox group
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param choices Character vector or named list. Options. Names are shown
#'   as labels, values are stored.
#' @param selected Character vector or \code{NULL}. Pre-selected choices.
#' @param inline Logical. Render horizontally when \code{TRUE}.
#'   Default: \code{FALSE}.
#' @param show_select_all Logical. Render "Select all" / "Deselect all"
#'   buttons. Default: \code{FALSE}.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_checkbox_group} descriptor.
#' @family inputs
#' @export
phs_input_checkbox_group <- function(label, id = NULL, choices = NULL,
                                     selected = NULL, inline = FALSE,
                                     show_select_all = FALSE, rules = NULL,
                                     help_text = NULL, width = NULL,
                                     visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(inline, "inline")
  validate_logical(show_select_all, "show_select_all")
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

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
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "checkbox_group"
    ),
    class = c("phs_input_checkbox_group", "phs_input")
  )
}


#' Select (dropdown) input
#'
#' @description
#' Unified select primitive supporting three rendering modes, chosen
#' implicitly from the shape of \code{choices}:
#' \itemize{
#'   \item \strong{flat} - atomic vector (named or unnamed). Renders as a
#'         flat selectize dropdown.
#'   \item \strong{grouped} - named list whose elements are atomic vectors.
#'         Renders as selectize with \code{<optgroup>} headings.
#'   \item \strong{tree} - nested list with at least one list-valued element.
#'         Renders as the \code{.phs-tree-select} custom component with
#'         collapsible branches.
#' }
#'
#' See \code{\link{detect_select_mode}} for the detection rule.
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param choices Character vector, named list of atomics, or nested list.
#' @param selected Character vector or \code{NULL}. Pre-selected values.
#' @param multiple Logical. Allow multiple selection. Default: \code{FALSE}.
#' @param placeholder Character or \code{NULL}. Placeholder shown when nothing
#'   is selected.
#' @param all_option Character or \code{NULL}. Multi-select only. Label
#'   for an "All" tree branch wrapping the choices: native parent <->
#'   children checkbox propagation handles the "branch checked = all
#'   leaves checked = no filter" interaction. Silently ignored on
#'   single-select, the constructor still accepts the argument so that
#'   filter subclasses can pass it through unchanged.
#' @param search Logical. Show a search box inside the dropdown panel.
#'   Default: \code{TRUE}.
#' @param max_select Integer or \code{NULL}. Maximum number of items the user
#'   may select. \code{NULL} (default) means no limit. When set, the widget
#'   displays a \code{"X / N selected"} progress counter and disables further
#'   selection once the limit is reached.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_select} descriptor.
#' @family inputs
#' @export
phs_input_select <- function(label, id = NULL, choices = NULL, selected = NULL,
                             multiple = FALSE, placeholder = NULL,
                             all_option = NULL, search = TRUE,
                             max_select = NULL,
                             rules = NULL, help_text = NULL, width = NULL,
                             visible_when = NULL) {
  if (!is.null(choices) && .is_tree_shape(choices)) {
    stop(
      "phs_input_select() does not accept hierarchical choices. Use ",
      "phs_input_select_tree() for tree-shaped data.",
      call. = FALSE
    )
  }
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(multiple, "multiple")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(all_option, "all_option", allow_null = TRUE)
  validate_logical(search, "search")
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  if (!is.null(choices) && !is.character(choices) && !is.list(choices)) {
    stop("'choices' must be a character vector, a list, or NULL",
         call. = FALSE)
  }

  if (!is.null(max_select)) {
    validate_numeric(as.numeric(max_select), "max_select", min = 1)
    max_select <- as.integer(max_select)
  }

  if (!isTRUE(multiple)) all_option <- NULL

  structure(
    list(
      id = id,
      label = label,
      choices = choices,
      selected = selected,
      multiple = multiple,
      placeholder = placeholder,
      all_option = all_option,
      search = search,
      max_select = max_select,
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "select"
    ),
    class = c("phs_input_select", "phs_input")
  )
}


#' Tree-select form input (hierarchical)
#'
#' Form-input mirror of \code{\link{phs_filter_select_tree}()}. Use inside
#' \code{\link{phs_form}()} when the choice space is hierarchical.
#'
#' @inheritParams phs_input_select
#' @param choices A nested named list with at least one list-valued element,
#'   or containing \code{\link{phs_tree_group}()} entries.
#' @param expand_level Integer. Number of tree levels expanded on load.
#' @param multi_level Logical. Constrain multi-select to a single tree
#'   depth at a time. Default: \code{FALSE}.
#'
#' @return A \code{phs_input_select_tree} descriptor.
#' @family inputs
#' @export
phs_input_select_tree <- function(label, id = NULL, choices = NULL,
                                  selected = NULL, multiple = TRUE,
                                  placeholder = NULL, all_option = NULL,
                                  search = TRUE, expand_level = 1L,
                                  max_select = NULL, multi_level = FALSE,
                                  rules = NULL, help_text = NULL,
                                  width = NULL, visible_when = NULL) {
  if (!is.null(choices) && !.is_tree_shape(choices)) {
    stop(
      "phs_input_select_tree() requires hierarchical `choices` ",
      "(a nested named list, or containing phs_tree_group() entries). ",
      "For flat or grouped lists use phs_input_select().",
      call. = FALSE
    )
  }
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(multiple, "multiple")
  validate_logical(multi_level, "multi_level")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(all_option, "all_option", allow_null = TRUE)
  validate_logical(search, "search")
  validate_numeric(as.numeric(expand_level), "expand_level", min = 0)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")
  if (!is.null(max_select)) {
    validate_numeric(as.numeric(max_select), "max_select", min = 1)
    max_select <- as.integer(max_select)
  }

  if (!isTRUE(multiple)) {
    all_option  <- NULL
    max_select  <- NULL
    multi_level <- FALSE
  }

  structure(
    list(
      id           = id,
      label        = label,
      choices      = choices,
      selected     = selected,
      multiple     = multiple,
      placeholder  = placeholder,
      all_option   = all_option,
      search       = search,
      expand_level = as.integer(expand_level),
      max_select   = max_select,
      multi_level  = isTRUE(multi_level),
      rules        = rules,
      help_text    = help_text,
      width        = width,
      visible_when = visible_when,
      input_type   = "select"
    ),
    class = c("phs_input_select_tree", "phs_input_select", "phs_input")
  )
}


#' Search-first select form input (type-ahead combobox)
#'
#' Form-input mirror of \code{\link{phs_filter_select_search}()}.
#'
#' @inheritParams phs_input_select
#' @param show_group_labels Logical. When \code{choices} is a named list of
#'   vectors, append the group label as a suffix on each result item.
#'   Default: \code{TRUE}.
#' @param min_chars Integer. Minimum characters typed before search engages.
#'   Default: \code{1L}.
#' @param max_results Integer. Maximum number of search results displayed.
#'   Default: \code{50L}.
#'
#' @return A \code{phs_input_select_search} descriptor.
#' @family inputs
#' @export
phs_input_select_search <- function(label, id = NULL, choices = NULL,
                                    selected = NULL, multiple = FALSE,
                                    placeholder = "Search...",
                                    show_group_labels = TRUE,
                                    min_chars = 1L, max_results = 50L,
                                    rules = NULL, help_text = NULL,
                                    width = NULL, visible_when = NULL) {
  if (!is.null(choices) && .is_tree_shape(choices)) {
    stop(
      "phs_input_select_search() does not accept hierarchical choices. ",
      "Use phs_input_select_tree() for tree-shaped data.",
      call. = FALSE
    )
  }
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_logical(multiple, "multiple")
  validate_logical(show_group_labels, "show_group_labels")
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  validate_numeric(as.numeric(min_chars), "min_chars", min = 0)
  validate_numeric(as.numeric(max_results), "max_results", min = 1)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  structure(
    list(
      id                = id,
      label             = label,
      choices           = choices,
      selected          = selected,
      multiple          = multiple,
      placeholder       = placeholder,
      all_option        = NULL,
      search            = TRUE,
      rules             = rules,
      help_text         = help_text,
      width             = width,
      visible_when      = visible_when,
      input_type        = "select",
      show_group_labels = isTRUE(show_group_labels),
      min_chars         = as.integer(min_chars),
      max_results       = as.integer(max_results)
    ),
    class = c("phs_input_select_search", "phs_input_select", "phs_input")
  )
}


#' Level + value scope form input (compound select)
#'
#' Form-input mirror of \code{\link{phs_filter_select_scoped}()}. Same
#' API: wide-format \code{levels = c(label = column)} for record-level
#' data, or \code{phs_scoped_lookup()} for long-format lookup tables.
#'
#' @inheritParams phs_filter_select_scoped
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_select_scoped} descriptor.
#' @family inputs
#' @export
phs_input_select_scoped <- function(label,
                                    data,
                                    levels,
                                    id             = NULL,
                                    top_level      = NULL,
                                    all_label      = "All",
                                    selected_level = NULL,
                                    selected_value = NULL,
                                    level_label    = NULL,
                                    value_label    = NULL,
                                    multiple       = FALSE,
                                    search         = TRUE,
                                    rules          = NULL,
                                    help_text      = NULL,
                                    width          = NULL,
                                    visible_when   = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(all_label, "all_label")
  validate_string(top_level,   "top_level",   allow_null = TRUE)
  validate_string(level_label, "level_label", allow_null = TRUE)
  validate_string(value_label, "value_label", allow_null = TRUE)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  validate_logical(multiple, "multiple")
  validate_logical(search, "search")
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

  if (is.null(level_label) != is.null(value_label)) {
    stop(
      "`level_label` and `value_label` must be set together, or neither.",
      call. = FALSE
    )
  }

  norm <- .normalise_scoped_levels(levels, data)
  level_labels <- names(norm$level_choices)

  if (!is.null(top_level)) {
    if (top_level %in% level_labels) {
      stop(sprintf(
        "`top_level = \"%s\"` collides with an existing level in `levels`.",
        top_level
      ), call. = FALSE)
    }
    norm$level_choices <- c(
      stats::setNames(list(character(0)), top_level),
      norm$level_choices
    )
    level_labels <- c(top_level, level_labels)
  }

  if (is.null(selected_level)) selected_level <- level_labels[[1L]]

  structure(
    list(
      id             = id,
      label          = label,
      mode           = norm$mode,
      data           = norm$data,
      levels         = norm$levels,
      level_choices  = norm$level_choices,
      level_column   = norm$level_column,
      value_column   = norm$value_column,
      top_level      = top_level,
      all_label      = all_label,
      selected_level = selected_level,
      selected_value = selected_value,
      level_label    = level_label,
      value_label    = value_label,
      multiple       = isTRUE(multiple),
      search         = isTRUE(search),
      rules          = rules,
      help_text      = help_text,
      width          = width,
      visible_when   = visible_when,
      input_type     = "select"
    ),
    class = c("phs_input_select_scoped", "phs_input_select", "phs_input")
  )
}


#' Single date input
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Date, character, or \code{NULL}. Default date.
#' @param min Date, character, or \code{NULL}. Earliest selectable date.
#' @param max Date, character, or \code{NULL}. Latest selectable date.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_date} descriptor.
#' @family inputs
#' @export
phs_input_date <- function(label, id = NULL, value = NULL, min = NULL,
                           max = NULL, rules = NULL, help_text = NULL,
                           width = NULL, visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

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
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "date"
    ),
    class = c("phs_input_date", "phs_input")
  )
}


#' Date range input
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param start Date, character, or \code{NULL}. Start of range.
#' @param end Date, character, or \code{NULL}. End of range.
#' @param min Date, character, or \code{NULL}. Earliest selectable.
#' @param max Date, character, or \code{NULL}. Latest selectable.
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_range_date} descriptor.
#' @family inputs
#' @export
phs_input_range_date <- function(label, id = NULL, start = NULL, end = NULL,
                                 min = NULL, max = NULL, rules = NULL,
                                 help_text = NULL, width = NULL,
                                 visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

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
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "range_date"
    ),
    class = c("phs_input_range_date", "phs_input")
  )
}


#' Numeric range slider
#'
#' @param label Character. Input label.
#' @param id Character or \code{NULL}. Input id.
#' @param value Numeric of length 2. Default selection. Defaults to
#'   \code{c(min, max)} (filter "all" state).
#' @param min Numeric. Slider minimum.
#' @param max Numeric. Slider maximum.
#' @param step Numeric or \code{NULL}. Step increment. Default \code{NULL}
#'   (Shiny picks a sensible default).
#' @param rules Named list of validation rules, or \code{NULL}. See
#'   \link{form_rules} for the supported rules and how to write them.
#'   Default: \code{NULL}.
#' @param help_text Character or \code{NULL}. Help text.
#' @param width Character or \code{NULL}. CSS width override.
#' @param visible_when Function or \code{NULL}. Conditional visibility.
#'
#' @return A \code{phs_input_range} descriptor.
#' @family inputs
#' @export
phs_input_range <- function(label, id = NULL, value = NULL, min, max,
                            step = NULL, rules = NULL, help_text = NULL,
                            width = NULL, visible_when = NULL) {
  validate_string(label, "label")
  if (is.null(id)) id <- generate_form_id(label)
  validate_string(id, "id")
  validate_numeric(min, "min")
  validate_numeric(max, "max")
  if (!is.null(step)) validate_numeric(step, "step", min = 0)
  validate_string(help_text, "help_text", allow_null = TRUE)
  validate_string(width, "width", allow_null = TRUE)
  rules <- build_rules(rules)
  if (!is.null(visible_when)) validate_function(visible_when, "visible_when")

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
      rules = rules,
      help_text = help_text,
      width = width,
      visible_when = visible_when,
      input_type = "range"
    ),
    class = c("phs_input_range", "phs_input")
  )
}
