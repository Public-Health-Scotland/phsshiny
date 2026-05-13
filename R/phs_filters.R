#' Filter Descriptors
#'
#' @description
#' Declarative filter descriptors for data explorer pages. Filters follow
#' the same descriptor pattern as content descriptors and automatically
#' bind to data-displaying components (tables, charts, KPIs) on the page.
#'
#' All filters store their state in the session.
#'
#' @section Filter Types:
#' \itemize{
#'   \item \strong{phs_filter_select} -- Dropdown selection. Single-select
#'     renders as a flat clickable listbox; multi-select renders as a
#'     checkbox tree (with an optional "All" branch wrapping the choices).
#'   \item \strong{phs_filter_range} -- Numeric range (min/max number inputs).
#'     Inactive when the range spans the full declared min/max.
#'   \item \strong{phs_filter_date_range} -- Date range picker. Inactive when
#'     the dates span the full declared start/end.
#'   \item \strong{phs_filter_custom} -- Custom filter with user-defined UI
#'     and \code{filter_func}; an optional \code{reset_func} owns the
#'     reset behaviour for non-trivial input types.
#' }
#'
#' @section Default values and Clear / Reset semantics:
#' Every descriptor has a \emph{documented default} that the per-filter Clear
#' button restores to: \code{selected} for select, \code{value} for range
#' / date_range, \code{default_value} for custom. Two distinct ideas behind
#' the filter UI:
#'
#' \itemize{
#'   \item \emph{No filter applied} -- the value doesn't restrict any rows.
#'     For multi-select this is "every choice selected"; for range / date
#'     range it's "value spans the full declared bounds"; for custom it's
#'     \code{identical(value, default_value)}.
#'   \item \emph{Value equals default} -- the input matches the documented
#'     default and Clear has nothing to revert to. Drives Clear / Reset
#'     button visibility on a per-filter basis.
#' }
#'
#' These can disagree: \code{phs_filter_select(..., selected = "2024")}
#' represents a filter (not no-filter) but Clear can only restore "2024".
#'
#' @section Automatic Binding:
#' When filters are defined in a \code{phs_control_panel}, they automatically apply
#' to all data components on the page:
#' \itemize{
#'   \item \code{phs_table()} -- Rows filtered before display
#'   \item \code{phs_chart()} -- Data filtered before plotting
#'   \item \code{phs_kpi()} -- Values computed from filtered data
#' }
#'
#' Components can opt out or select specific filters:
#' \preformatted{
#' phs_table(data)  # Apply all filters (default)
#' phs_table(data, filters = c("board", "year"))  # Apply specific filters
#' phs_table(data, filters = NULL)  # Disable all filters
#' }
#'
#' @section Filter Captions:
#' Every data component shows a "Filtered by: ..." caption listing the
#' active filters at all times (governance / transparency). Captions cover
#' \strong{global, page-scoped, and component-scoped} filters - a chart with
#' its own \code{controls = phs_control_panel(...)} discloses every filter
#' that touched its data. Filter ids are deduplicated across scopes (most-
#' local wins) so a like-named filter never appears twice in the same
#' caption.
#'
#' @name filters
#' @keywords internal
NULL


# ==============================================================================
# phs_tree_group — choice-tree helper
# ==============================================================================
#
# A labelled, non-selectable heading inside the `choices` of
# `phs_filter_select()` or `phs_input_select()`. Lives next to
# `phs_filter_select` because the filter is its primary consumer.

#' Labelled, non-selectable heading inside a tree-select
#'
#' @description
#' Wraps a set of child choices under a labelled heading inside a
#' tree-select dropdown. The heading itself carries no checkbox and
#' cannot be selected.
#'
#' Use inside the \code{choices} of \code{\link{phs_filter_select}()}
#' (or \code{\link[=phs_input_select]{phs_input_select}()}) when you
#' want to separate a branch's children into named groups.
#'
#' @param label Character. The heading text. Validated as a non-empty
#'   string.
#' @param ... Child choices: atomic values (treated as leaves), nested
#'   lists (treated as sub-branches), or further \code{phs_tree_group()}
#'   objects.
#'
#' @return An S3 object inheriting class
#'   \code{c("phs_tree_group", "phs_choice")}. The tree renderer
#'   recognises this class and emits a \code{<li class="phs-tree-group">}
#'   heading row before its children.
#'
#' @examples
#' \dontrun{
#' # A "Scotland" branch with labelled groups for its two child kinds.
#' phs_filter_select(
#'   id = "geography",
#'   column = "Area",
#'   label = "Geography",
#'   choices = list(
#'     Scotland = list(
#'       phs_tree_group("Primary care",
#'         "Dental care", "Disease screening", "Eye care", "General practice"
#'       ),
#'       phs_tree_group("Urgent and unscheduled care",
#'         "Emergency department", "Minor injuries unit", "Single specialty"
#'       )
#'     )
#'   ),
#'   multiple = TRUE
#' )
#' }
#'
#' @seealso \code{\link{phs_filter_select}()}
#' @export
phs_tree_group <- function(label, ...) {
  validate_string(label, "label")
  children <- list(...)
  structure(
    list(label = label, children = children),
    class = c("phs_tree_group", "phs_choice")
  )
}


# ==============================================================================
# phs_filter_select
# ==============================================================================

#' Select Filter
#'
#' @description
#' Creates a select / dropdown filter that matches values in a data column.
#' Supports single or multiple selection.
#'
#' For multi-select with \code{all_option}, the "All" label is rendered as a
#' \strong{tree branch} wrapping the choices as children. Native tree-checkbox
#' semantics handle the parent <-> descendants linking - clicking the "All"
#' branch checks every leaf, unchecking any leaf flips the branch to an
#' indeterminate state. When every leaf is checked, the filter applies no
#' restriction.
#'
#' For single-select, \code{all_option} is silently ignored - a single-select
#' filter is exclusionary by definition (the user must pick exactly one
#' value), so a generic "show everything" option doesn't fit. Use
#' \code{multiple = TRUE} if you need an "all" affordance, or
#' \code{\link{phs_switch}()} when the need is to toggle options (an 
#' aggregation / faceting concern, not a filter concern).
#'
#' @param id Character. Filter input ID (unique within page). Used in URL
#'   query parameters and for opting in/out of filters.
#' @param column Character. Data column name to filter on. Must match a
#'   column in the data passed to tables/charts/KPIs.
#' @param label Character. Filter label displayed to users.
#' @param choices Character vector or named character vector, or \code{NULL}.
#'   If named, names are shown to users and values are matched against data.
#'   If \code{NULL}, \code{data} must be provided and choices are derived
#'   from the unique sorted non-NA values in \code{column}.
#'   Can also be computed dynamically, e.g.
#'   \code{choices = unique(sort(my_data$Board))}.
#' @param data Data frame or \code{NULL}. When \code{choices} is \code{NULL},
#'   unique sorted values from \code{data[[column]]} are used as choices.
#'   Ignored when \code{choices} is provided.
#' @param selected Character or \code{NULL}. Default selection(s).
#'   When \code{NULL}:
#'   \itemize{
#'     \item Multi-select: defaults to all choices (no rows excluded).
#'     \item Single-select: defaults to the first choice.
#'   }
#'   Supplying an explicit \code{selected} sets the documented default for
#'   the per-filter Clear button - pressing Clear restores this value.
#' @param multiple Logical. Allow multiple selections? Default: \code{FALSE}.
#' @param all_option Character or \code{NULL}. Multi-select only. Label for
#'   an "All" branch wrapping the choices: selecting it checks every leaf
#'   (which equals "no filter applied"). Silently ignored for single-select.
#'   Default: \code{"All"}.
#' @param search Logical. Show a search box inside the dropdown panel. The
#'   box is auto-suppressed for short lists (5 or fewer leaves) so it
#'   doesn't clutter small filters; set \code{search = FALSE} to force-hide
#'   it on longer lists. Default: \code{TRUE}.
#' @param expand_level Integer. Number of tree-hierarchy levels expanded on
#'   load. Ignored for flat / grouped choices. Default: \code{1L} (only the
#'   top level is expanded; deeper branches start collapsed).
#' @param max_select Integer or \code{NULL}. Maximum number of items the
#'   user may select. \code{NULL} (default) means no limit. Multi-select
#'   only. When set, further selection is blocked once the cap is reached;
#'   a \code{"X / N selected"} counter is shown if
#'   \code{max_select_counter = TRUE}.
#' @param max_select_counter Logical. Whether to show the
#'   \code{"X / N selected"} progress counter beside the trigger when
#'   \code{max_select} is set. Default: \code{TRUE}.
#' @param multi_level Logical. Multi-select only. When \code{TRUE},
#'   the live selection is constrained to a single tree level at a
#'   time: selecting an item at a different depth clears the existing
#'   selection and starts a fresh one at the new level. Combined with
#'   \code{max_select = N} it enforces "N items at the same level"
#'   (useful for "compare two health boards" or "compare two GP
#'   practices" but never a mix). Default: \code{FALSE} (selection
#'   may span any level).
#' @param placeholder Character or \code{NULL}. Placeholder shown in the
#'   trigger button when no value is selected. Default: \code{NULL} (the
#'   component falls back to the localised default \code{"Select…"}).
#' @param optional Logical. Whether the filter is hidden until the user adds
#'   it via the panel's "Edit filters" affordance. Default: \code{FALSE}
#'   (always visible).
#'
#' @section Choice shapes:
#' \code{choices} accepts three shapes. The shape determines how the
#' dropdown renders.
#' \describe{
#'   \item{Flat}{A character vector, optionally named. Renders as a list
#'     of leaves with no nesting. Example: \code{c("A", "B", "C")}.}
#'   \item{Grouped}{A named list of character vectors. Group names render
#'     as non-selectable branch headings; values become leaves under
#'     each branch. Example:
#'     \code{list(East = c("Fife", "Lothian"), South = "Borders")}.}
#'   \item{Tree}{A nested named list (at least one element is itself a
#'     list). Renders as a fully nested tree with collapsible branches.}
#' }
#' For labelled headings inside a tree (e.g. "Health Boards" and
#' "GP Practices" as labels under a "Scotland" parent), wrap children
#' in \code{\link{phs_tree_group}()}.
#'
#' @return A \code{phs_filter_select} descriptor.
#'
#' @examples
#' \dontrun{
#' # Auto-derive choices from data (unique sorted values of the column)
#' phs_filter_select(
#'   id = "board",
#'   column = "Board",
#'   label = "NHS Board",
#'   data = hospital_data  # choices derived from unique(hospital_data$Board)
#' )
#'
#' # Multi-select with "All" branch (the default for multiple = TRUE).
#' # Selecting "All boards" checks every child; unchecking any leaf marks
#' # the branch indeterminate. With every leaf checked, no rows are excluded.
#' phs_filter_select(
#'   id = "board",
#'   column = "Board",
#'   label = "NHS Board",
#'   choices = c("NHS Ayrshire and Arran", "NHS Borders", "NHS Shetland"),
#'   multiple = TRUE,
#'   all_option = "All boards"
#' )
#'
#' # Single-select: pick exactly one value. all_option is ignored here
#' phs_filter_select(
#'   id = "metric",
#'   column = "Metric",
#'   label = "Metric",
#'   choices = c("Admissions", "Bed days", "Length of stay"),
#'   selected = "Admissions"
#' )
#'
#' # Named choices (display label vs stored value)
#' phs_filter_select(
#'   id = "region",
#'   column = "Region_Code",
#'   label = "Region",
#'   choices = c("East" = "E", "West" = "W", "North" = "N", "South" = "S")
#' )
#' }
#'
#' @seealso \code{\link{phs_control_panel}()}, \code{\link{phs_page}()},
#'   \code{\link{phs_switch}()} for view-mode toggles (aggregation / facet).
#'
#' @export
phs_filter_select <- function(id, column, label,
                              choices = NULL,
                              data = NULL,
                              selected = NULL,
                              multiple = FALSE,
                              all_option = "All",
                              search = TRUE,
                              expand_level = 1L,
                              max_select = NULL,
                              max_select_counter = TRUE,
                              multi_level = FALSE,
                              placeholder = NULL,
                              optional = FALSE) {
  validate_string(id, "id")
  validate_string(column, "column")
  validate_string(label, "label")
  validate_logical(multiple, "multiple")
  validate_logical(search, "search")
  validate_logical(max_select_counter, "max_select_counter")
  validate_logical(multi_level, "multi_level")
  validate_numeric(as.numeric(expand_level), "expand_level", min = 0)
  validate_string(placeholder, "placeholder", allow_null = TRUE)

  if (!is.null(max_select)) {
    validate_numeric(as.numeric(max_select), "max_select", min = 1)
    max_select <- as.integer(max_select)
  }

  if (!is.null(all_option)) {
    validate_string(all_option, "all_option")
  }

  # `all_option`, `max_select`, and `multi_level` are multi-select-only
  # concepts. Silently dropping (rather than erroring) keeps the default
  # `all_option = "All"` from being intrusive when the caller flips
  # `multiple` from TRUE to FALSE.
  if (!isTRUE(multiple)) {
    all_option <- NULL
    max_select <- NULL
    multi_level <- FALSE
  }

  # Auto-derive choices from data if not supplied
  if (is.null(choices)) {
    if (!is.null(data)) {
      if (!is.data.frame(data)) {
        stop("'data' must be a data frame", call. = FALSE)
      }
      if (!column %in% names(data)) {
        stop(
          sprintf("Column '%s' not found in 'data'", column),
          call. = FALSE
        )
      }
      choices <- sort(unique(stats::na.omit(data[[column]])))
    } else {
      stop(
        "Either 'choices' or 'data' must be provided for phs_filter_select()",
        call. = FALSE
      )
    }
  }

  # Get raw choice values (strip names)
  choice_values <- if (is.null(names(choices))) choices else unname(choices)

  # Determine default selected value.
  #
  # Multi-select default = every choice selected. With the "All" branch
  # rendering, that's also the no-filter state.
  #
  # Single-select default = first choice. Single-select cannot be empty
  # at the input level, and there is no "all" affordance.
  if (is.null(selected)) {
    selected <- if (multiple) choice_values else choice_values[[1L]]
  }

  structure(
    list(
      id = id,
      column = column,
      label = label,
      choices = choices,
      selected = selected,
      multiple = multiple,
      all_option = all_option,
      search = search,
      expand_level = as.integer(expand_level),
      max_select = max_select,
      max_select_counter = max_select_counter,
      multi_level = isTRUE(multi_level),
      placeholder = placeholder,
      optional = isTRUE(optional)
    ),
    class = c("phs_filter_select", "phs_input_select",
              "phs_filter", "phs_input", "phs_descriptor")
  )
}


# ==============================================================================
# phs_filter_range
# ==============================================================================

#' Range Filter
#'
#' @description
#' Creates a numeric range slider filter for continuous data.
#'
#' @param id Character. Filter input ID.
#' @param column Character. Data column name to filter on.
#' @param label Character. Filter label.
#' @param min Numeric. Minimum value.
#' @param max Numeric. Maximum value.
#' @param value Numeric vector of length 2. Default range. Default: \code{c(min, max)}.
#' @param step Numeric. Step size. Default: \code{1}.
#' @param optional Logical. Whether the filter is hidden until the user adds
#'   it via the panel's "Edit filters" affordance. Default: \code{FALSE}.
#'
#' @return A \code{phs_filter_range} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_filter_range(
#'   id = "year_range",
#'   column = "Year",
#'   label = "Year Range",
#'   min = 2020,
#'   max = 2024,
#'   value = c(2020, 2024),
#'   step = 1
#' )
#'
#' # Decimal step for continuous data
#' phs_filter_range(
#'   id = "age_range",
#'   column = "Age",
#'   label = "Age Range",
#'   min = 0,
#'   max = 100,
#'   step = 0.1
#' )
#' }
#'
#' @export
phs_filter_range <- function(id, column, label,
                             min, max, value = c(min, max),
                             step = 1, optional = FALSE) {
  validate_string(id, "id")
  validate_string(column, "column")
  validate_string(label, "label")
  validate_numeric(min, "min")
  validate_numeric(max, "max")
  validate_numeric(step, "step")

  if (length(value) != 2) {
    stop("value must be a numeric vector of length 2", call. = FALSE)
  }

  if (min >= max) {
    stop("min must be less than max", call. = FALSE)
  }

  structure(
    list(
      id = id,
      column = column,
      label = label,
      min = min,
      max = max,
      value = value,
      step = step,
      optional = isTRUE(optional)
    ),
    class = c("phs_filter_range", "phs_input_range",
              "phs_filter", "phs_input", "phs_descriptor")
  )
}


# ==============================================================================
# phs_filter_date_range
# ==============================================================================

#' Date Range Filter
#'
#' @description
#' Creates a date range picker filter for date columns.
#'
#' @param id Character. Filter input ID.
#' @param column Character. Data column name to filter on (Date or character).
#' @param label Character. Filter label.
#' @param start Date or character. Start date (coerced to Date if character).
#' @param end Date or character. End date (coerced to Date if character).
#' @param value Date vector of length 2 or \code{NULL}. Default range.
#'   Default: \code{c(start, end)}.
#' @param optional Logical. Whether the filter is hidden until the user adds
#'   it via the panel's "Edit filters" affordance. Default: \code{FALSE}.
#'
#' @return A \code{phs_filter_date_range} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_filter_date_range(
#'   id = "admission_dates",
#'   column = "Admission_Date",
#'   label = "Admission Date Range",
#'   start = as.Date("2020-01-01"),
#'   end = as.Date("2024-12-31")
#' )
#'
#' # Using character dates (auto-converted)
#' phs_filter_date_range(
#'   id = "dates",
#'   column = "Date",
#'   label = "Date Range",
#'   start = "2020-01-01",
#'   end = "2024-12-31"
#' )
#' }
#'
#' @export
phs_filter_date_range <- function(id, column, label,
                                   start, end,
                                   value = c(start, end),
                                   optional = FALSE) {
  validate_string(id, "id")
  validate_string(column, "column")
  validate_string(label, "label")

  # Coerce to Date if character
  start <- as.Date(start)
  end <- as.Date(end)

  if (!is.null(value)) {
    value <- as.Date(value)

    if (length(value) != 2) {
      stop("value must be a Date vector of length 2", call. = FALSE)
    }
  } else {
    value <- c(start, end)
  }

  if (start >= end) {
    stop("start must be before end", call. = FALSE)
  }

  structure(
    list(
      id = id,
      column = column,
      label = label,
      start = start,
      end = end,
      value = value,
      optional = isTRUE(optional)
    ),
    class = c("phs_filter_date_range", "phs_input_date_range",
              "phs_filter", "phs_input", "phs_descriptor")
  )
}


# ==============================================================================
# phs_filter_custom
# ==============================================================================

#' Custom Filter
#'
#' @description
#' Creates a custom filter with user-defined UI and filter logic. This is an
#' escape hatch for domain-specific filtering that doesn't fit the standard
#' patterns (select, range, date).
#'
#' @section Reset behaviour:
#' Pressing the per-filter Clear button or the main Reset button restores
#' the filter input to its declared default. For most cases the framework
#' figures out which Shiny \code{updateXxxInput()} to call from the shape of
#' \code{default_value} - these types are auto-handled:
#'
#' \itemize{
#'   \item Logical scalar (\code{TRUE} / \code{FALSE}) -> \code{updateCheckboxInput()}
#'   \item Numeric (any length) -> \code{updateNumericInput()} on the first element
#'   \item Character scalar -> \code{updateTextInput()}
#'   \item Character vector (length > 1) -> \code{updateSelectInput(selected = ...)}
#' }
#'
#' If your \code{default_value} doesn't match any of these (e.g. a Date, a
#' \code{POSIXct}, a custom S4 object, a list), supply an explicit
#' \code{reset_func}. It receives the Shiny \code{session} and the value to
#' reset to and is responsible for whichever \code{updateXxxInput()} call
#' fits the input you rendered in \code{ui}.
#'
#' Without \code{reset_func}, an unrecognised default-value type produces a
#' one-time warning at materialise time and the reset is not used for
#' that filter - the warning states which filter needs a \code{reset_func}.
#'
#' @param id Character. Filter input ID.
#' @param label Character. Filter label.
#' @param ui Function or htmltools tag. UI for the filter input.
#'   If a function, receives \code{ns} (namespace function) as argument
#'   and should return htmltools tags.
#' @param filter_func Function. Filtering logic with signature
#'   \code{function(df, value)}. Receives dataframe and filter value,
#'   returns filtered dataframe.
#' @param column Character or \code{NULL}. Data column name (optional).
#'   Used for documentation purposes. Default: \code{NULL}.
#' @param default_value The value the filter input resets to when Clear or
#'   Reset is pressed. Should match the initial value in your \code{ui}
#'   function - e.g. \code{FALSE} for a checkbox, \code{""} for a text input.
#'   Default: \code{FALSE}. See \emph{Reset behaviour} for the auto-handled
#'   types.
#' @param reset_func Function or \code{NULL}. Optional explicit reset
#'   handler with signature \code{function(session, value)}. Called when the
#'   filter is reset; should call the appropriate Shiny
#'   \code{updateXxxInput()}. Supply this when \code{default_value} is a type
#'   the heuristic doesn't auto-handle (Date, POSIXct, factor, list, ...).
#'   Default: \code{NULL} (use the heuristic).
#' @param optional Logical. Whether the filter is hidden until the user adds
#'   it via the panel's "Edit filters" affordance. Default: \code{FALSE}.
#' @param summary_fn Function or \code{NULL}. Called as \code{summary_fn(value)}
#'   to render the active-filter summary chip. Returns a character string. When
#'   \code{NULL}, the filter contributes no summary chip.
#'
#' @return A \code{phs_filter_custom} descriptor.
#'
#' @examples
#' \dontrun{
#' # Checkbox filter - default_value = FALSE is auto-handled.
#' phs_filter_custom(
#'   id = "high_readmissions",
#'   label = "High Readmission Rate Only",
#'   default_value = FALSE,
#'   ui = function(ns) {
#'     shiny::checkboxInput(ns("high_readmissions"),
#'                          "Show only high readmission rates (>10%)",
#'                          value = FALSE)
#'   },
#'   filter_func = function(df, value) {
#'     if (isTRUE(value)) df[df$ReadmissionRate > 10, ] else df
#'   }
#' )
#'
#' # Date filter - default_value is a Date, which the heuristic doesn't
#' # auto-handle, so supply reset_func explicitly.
#' phs_filter_custom(
#'   id = "since",
#'   label = "Since",
#'   default_value = as.Date("2020-01-01"),
#'   ui = function(ns) {
#'     shiny::dateInput(ns("since"), "Since",
#'                      value = as.Date("2020-01-01"))
#'   },
#'   filter_func = function(df, value) {
#'     if (is.null(value)) return(df)
#'     df[df$AdmissionDate >= value, ]
#'   },
#'   reset_func = function(session, value) {
#'     shiny::updateDateInput(session, "since", value = value)
#'   }
#' )
#' }
#'
#' @export
phs_filter_custom <- function(id, label, ui, filter_func,
                               column = NULL, default_value = FALSE,
                               reset_func = NULL,
                               optional = FALSE, summary_fn = NULL) {
  validate_string(id, "id")
  validate_string(label, "label")
  if (!is.null(column)) validate_string(column, "column")

  if (!is.function(ui) && !inherits(ui, "shiny.tag")) {
    stop("ui must be a function or htmltools tag", call. = FALSE)
  }

  if (!is.function(filter_func)) {
    stop("filter_func must be a function", call. = FALSE)
  }

  if (!is.null(reset_func) && !is.function(reset_func)) {
    stop("reset_func must be a function or NULL", call. = FALSE)
  }

  if (!is.null(summary_fn) && !is.function(summary_fn)) {
    stop("summary_fn must be a function or NULL", call. = FALSE)
  }

  structure(
    list(
      id = id,
      column = column,
      label = label,
      ui = ui,
      filter_func = filter_func,
      default_value = default_value,
      reset_func = reset_func,
      optional = isTRUE(optional),
      summary_fn = summary_fn
    ),
    class = c("phs_filter_custom", "phs_filter", "phs_descriptor")
  )
}


# ==============================================================================
# phs_switch
# ==============================================================================

#' Switch Control
#'
#' @description
#' Creates a segmented switch control for toggling between named options -
#' for example switching between "Counts" and "Rates" metrics. Unlike
#' filters, a switch does not remove rows from data; it signals a change in
#' \emph{how} data is displayed.
#'
#' Switch values are stored in \code{session$userData} under a key derived
#' from the page scope and switch ID. Use \code{\link{get_switch_value}()} to
#' read the current value inside \code{render_func} or custom server code.
#'
#' A \code{phs_switch} is placed inside \code{\link{phs_control_panel}()},
#' alongside any filter descriptors.
#'
#' @param id Character. Switch input ID (unique within page).
#' @param label Character. Label displayed above the switch buttons.
#' @param choices Named or unnamed character vector of option values.
#'   When named, names are shown to users and values are stored/returned
#'   by \code{get_switch_value()}.
#' @param selected Character or \code{NULL}. Default selected value.
#'   When \code{NULL} the first choice is selected.
#' @param optional Logical. Whether the switch is hidden until the user
#'   adds it via the "+ Add filter" menu. Default: \code{FALSE}.
#'
#' @return A \code{phs_switch} descriptor object.
#'
#' @examples
#' \dontrun{
#' # Toggle between display metrics in a control panel
#' phs_control_panel(
#'   phs_filter_select("board", "Board", "NHS Board", choices = boards),
#'   phs_switch(
#'     id       = "metric",
#'     label    = "View by",
#'     choices  = c("Counts" = "counts", "Rates" = "rates"),
#'     selected = "counts"
#'   )
#' )
#'
#' # Read the switch value inside a chart render function
#' phs_chart(
#'   render_func = function(data) {
#'     metric <- get_switch_value("metric") %||% "counts"
#'     col    <- if (metric == "counts") "Admissions" else "Rate"
#'     barplot(data[[col]], names.arg = data[["Year"]])
#'   },
#'   data = hospital_data
#' )
#' }
#'
#' @seealso \code{\link{phs_control_panel}()}, \code{\link{get_switch_value}()}
#'
#' @export
phs_switch <- function(id, label, choices, selected = NULL, optional = FALSE) {
  validate_string(id, "id")
  validate_string(label, "label")

  if (!is.character(choices) || length(choices) == 0L) {
    stop("'choices' must be a non-empty character vector", call. = FALSE)
  }

  choice_values <- if (is.null(names(choices))) choices else unname(choices)

  if (!is.null(selected)) {
    if (!selected %in% choice_values) {
      stop(
        sprintf("'selected' ('%s') must be one of the provided choices", selected),
        call. = FALSE
      )
    }
  } else {
    selected <- choice_values[[1L]]
  }

  structure(
    list(
      id       = id,
      label    = label,
      choices  = choices,
      selected = selected,
      optional = isTRUE(optional)
    ),
    class = c("phs_switch", "phs_descriptor")
  )
}
