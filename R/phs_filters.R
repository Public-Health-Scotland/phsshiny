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
#' The select family is split into variants that are chosen by the
#' shape of the choice data.
#' \itemize{
#'   \item \strong{phs_filter_select} - Flat dropdown (>50 options).
#'     Accepts a vector, named vector, or named list of vectors
#'     (visual grouping with flat semantics).
#'   \item \strong{phs_filter_select_tree} - Hierarchical tree-select for
#'     genuine tree-shaped data, supporting \code{expand_level},
#'     \code{multi_level}, and \code{\link{phs_tree_group}()} headings.
#'   \item \strong{phs_filter_select_search} - Type-ahead / search-first
#'     selector for very high option counts (50+).
#'   \item \strong{phs_filter_range} - Numeric range (min/max number inputs).
#'     Inactive when the range spans the full declared min/max.
#'   \item \strong{phs_filter_range_date} - Date range picker.
#'   \item \strong{phs_filter_custom} - Custom filter with user-defined UI
#'     and \code{filter_func} - an optional \code{reset_func} owns the
#'     reset behaviour for non-trivial input types.
#' }
#'
#' @section Selection model:
#' Every filter materialiser registers a typed selection slot via
#' \code{\link{register_slot}()} alongside its reactive in
#' \code{session$userData}. Framework code (and future drill-down handlers)
#' should read through \code{\link{read_selection}()} /
#' \code{\link{set_selection}()} / \code{\link{on_selection_change}()}
#' rather than touching raw \code{session$userData} keys directly.
#'
#' @section Default values and Clear / Reset semantics:
#' Every descriptor has a \emph{documented default} that the per-filter Clear
#' button restores to: \code{selected} for select-family filters,
#' \code{value} for range filters, \code{default_value} for custom. Two
#' distinct ideas behind the filter UI:
#'
#' \itemize{
#'   \item \emph{No filter applied} - the value doesn't restrict any rows.
#'     For multi-select this is "every choice selected"; for range / date
#'     range it's "value spans the full declared bounds"; for custom it's
#'     \code{identical(value, default_value)}.
#'   \item \emph{Value equals default} - the input matches the documented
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
#'   \item \code{phs_table()} - Rows filtered before display
#'   \item \code{phs_chart()} - Data filtered before plotting
#'   \item \code{phs_kpi()} - Values computed from filtered data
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
# phs_tree_group - choice-tree helper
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
#'       phs_tree_group(
#'         "Primary care",
#'         "Dental care", "Disease screening", "Eye care", "General practice"
#'       ),
#'       phs_tree_group(
#'         "Urgent and unscheduled care",
#'         "Emergency department", "Minor injuries unit", "Single specialty"
#'       )
#'     )
#'   ),
#'   multiple = TRUE
#' )
#' }
#'
#' @seealso \code{\link{phs_filter_select}()}
#' @family filters
#' @export
phs_tree_group <- function(label, ...) {
  validate_string(label, "label")
  children <- list(...)
  structure(
    list(label = label, children = children),
    class = c("phs_tree_group", "phs_choice")
  )
}


# A "tree-shape" choice is a list whose values contain at least one list
# element or at least one phs_tree_group() object. Used as a constructor-
# time guard so `phs_filter_select()` and `phs_filter_select_tree()` fail
# fast with a clear message when given the wrong shape.
.is_tree_shape <- function(choices) {
  if (!is.list(choices)) {
    return(FALSE)
  }
  any(vapply(choices, function(v) {
    is.list(v) || inherits(v, "phs_tree_group")
  }, logical(1)))
}


# Flatten any `choices` shape (flat vector / grouped list / nested tree
# / phs_tree_group entries) into the character vector of selectable leaf
# values. Used as the source-of-truth for default `selected` values, the
# "all-selected = no filter" equality check, and Clear-button defaults -
# every consumer needs the same flat list, so they all go through here.
#
# For nested branches, only the leaves are returned (branch values are
# derived state in the UI, not stored in the input value). For
# `phs_tree_group`, children are walked recursively.
.flat_choice_leaves <- function(choices) {
  if (is.null(choices) || length(choices) == 0L) {
    return(character(0L))
  }
  if (inherits(choices, "phs_tree_group")) {
    return(.flat_choice_leaves(choices$children))
  }
  if (!is.list(choices)) {
    return(as.character(choices))
  }
  out <- character(0L)
  for (el in choices) {
    if (inherits(el, "phs_tree_group")) {
      out <- c(out, .flat_choice_leaves(el$children))
    } else if (is.list(el)) {
      out <- c(out, .flat_choice_leaves(el))
    } else {
      out <- c(out, as.character(el))
    }
  }
  out
}


# ==============================================================================
# phs_filter_select
# ==============================================================================

#' Select filter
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
#' @param max_select Integer or \code{NULL}. Maximum number of items the
#'   user may select. \code{NULL} (default) means no limit. Multi-select
#'   only. When set, further selection is blocked once the cap is reached.
#' @param max_select_counter Logical. Show the \code{"X / N selected"}
#'   counter beside the trigger when \code{max_select} is set.
#'   Default: \code{TRUE}.
#' @param placeholder Character or \code{NULL}. Placeholder shown in the
#'   trigger button when no value is selected. Default: \code{NULL} (the
#'   component falls back to the localised default).
#' @param optional Logical. Whether the filter is hidden until the user adds
#'   it via the panel's "Edit filters" affordance. Default: \code{FALSE}
#'   (always visible).
#'
#' @section Choice shapes:
#' \code{choices} accepts two shapes. The shape determines how the
#' dropdown renders, semantics stay flat in both cases.
#' \describe{
#'   \item{Flat}{A character vector, optionally named. Renders as a list
#'     of leaves with no nesting. Example: \code{c("A", "B", "C")}.}
#'   \item{Grouped}{A named list of character vectors. Group names render
#'     as non-selectable branch headings; values become leaves under
#'     each branch. Example:
#'     \code{list(East = c("Fife", "Lothian"), South = "Borders")}.}
#' }
#' Hierarchical (tree) data requires \code{\link{phs_filter_select_tree}()},
#' which exposes tree-only options like \code{expand_level} and
#' \code{multi_level} and supports \code{\link{phs_tree_group}()} headings.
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
#'   data = hospital_data # choices derived from unique(hospital_data$Board)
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
#' @family filters
#' @export
phs_filter_select <- function(id = NULL, column, label,
                              choices = NULL,
                              data = NULL,
                              selected = NULL,
                              multiple = FALSE,
                              all_option = "All",
                              search = TRUE,
                              max_select = NULL,
                              max_select_counter = TRUE,
                              placeholder = NULL,
                              optional = FALSE) {
  if (!is.null(choices) && .is_tree_shape(choices)) {
    stop(
      "phs_filter_select() does not accept hierarchical choices. Use ",
      "phs_filter_select_tree() for tree-shaped data.",
      call. = FALSE
    )
  }
  validate_string(column, "column")
  validate_string(label, "label")
  id <- resolve_descriptor_id(id, label)
  validate_logical(multiple, "multiple")
  validate_logical(search, "search")
  validate_logical(max_select_counter, "max_select_counter")
  validate_string(placeholder, "placeholder", allow_null = TRUE)

  if (!is.null(max_select)) {
    validate_numeric(as.numeric(max_select), "max_select", min = 1)
    max_select <- as.integer(max_select)
  }

  if (!is.null(all_option)) {
    validate_string(all_option, "all_option")
  }

  # `all_option` and `max_select` are multi-select-only concepts. Silently
  # dropping (rather than erroring) keeps the default `all_option = "All"`
  # from being intrusive when the caller flips `multiple` from TRUE to FALSE.
  if (!isTRUE(multiple)) {
    all_option <- NULL
    max_select <- NULL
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

  # Flat list of leaf values, regardless of choice shape (flat / grouped
  # / tree). The input always reports a flat character vector of selected
  # leaves (no branch values), so default `selected` and the no-filter
  # equality check both compare against this flat shape.
  choice_leaves <- .flat_choice_leaves(choices)

  # Determine default selected value.
  #
  # Multi-select default = every leaf selected. With the "All" branch
  # rendering, that's also the no-filter state.
  #
  # Single-select default = first leaf. Single-select cannot be empty
  # at the input level, and there is no "all" affordance.
  if (is.null(selected)) {
    selected <- if (multiple) choice_leaves else choice_leaves[[1L]]
  }

  structure(
    list(
      id                 = id,
      column             = column,
      label              = label,
      choices            = choices,
      selected           = selected,
      multiple           = multiple,
      all_option         = all_option,
      search             = search,
      max_select         = max_select,
      max_select_counter = max_select_counter,
      placeholder        = placeholder,
      optional           = isTRUE(optional)
    ),
    class = c(
      "phs_filter_select", "phs_input_select",
      "phs_filter", "phs_input", "phs_descriptor"
    )
  )
}


# ==============================================================================
# phs_filter_select_tree
# ==============================================================================

#' Tree-select filter (hierarchical)
#'
#' Hierarchical tree-select filter for genuinely tree-shaped choice data.
#' Use when items have parent / child relationships the user should be
#' able to expand, collapse, and select across. See
#' \code{\link{phs_filter_select}()} for flat / visually-grouped data and
#' \code{\link{phs_filter_select_search}()} when leaf counts are very high.
#'
#' @inheritParams phs_filter_select
#' @param choices A nested named list; at least one element must itself be
#'   a list (or a \code{\link{phs_tree_group}()} object).
#' @param expand_level Integer. Number of tree levels expanded on load.
#'   Default: \code{1L}.
#' @param max_select_counter Logical. Show the \code{"X / N selected"}
#'   counter beside the trigger when \code{max_select} is set.
#'   Default: \code{TRUE}.
#' @param multi_level Logical. Constrain multi-select to a single tree
#'   depth at a time - selecting an item at a different depth clears
#'   the existing selection. Useful for "compare N items at the same
#'   level" patterns when combined with \code{max_select}. Multi-select
#'   only. Default: \code{FALSE}.
#'
#' @return A \code{phs_filter_select_tree} descriptor.
#' @family filters
#' @export
phs_filter_select_tree <- function(id = NULL, column, label,
                                   choices = NULL, data = NULL,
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
  if (is.null(choices) && is.null(data)) {
    stop(
      "phs_filter_select_tree() requires `choices` or `data`.",
      call. = FALSE
    )
  }
  if (!is.null(choices) && !.is_tree_shape(choices)) {
    stop(
      "phs_filter_select_tree() requires hierarchical `choices` ",
      "(a nested named list with at least one list-valued element, or ",
      "containing phs_tree_group() entries). For flat or grouped lists ",
      "use phs_filter_select().",
      call. = FALSE
    )
  }
  validate_string(column, "column")
  validate_string(label, "label")
  id <- resolve_descriptor_id(id, label)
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
  if (!is.null(all_option)) validate_string(all_option, "all_option")

  if (!isTRUE(multiple)) {
    all_option <- NULL
    max_select <- NULL
    multi_level <- FALSE
  }

  if (is.null(choices)) {
    if (!is.data.frame(data)) {
      stop("'data' must be a data frame", call. = FALSE)
    }
    if (!column %in% names(data)) {
      stop(sprintf("Column '%s' not found in 'data'", column),
        call. = FALSE
      )
    }
    choices <- sort(unique(stats::na.omit(data[[column]])))
  }

  choice_leaves <- .flat_choice_leaves(choices)
  if (is.null(selected)) {
    selected <- if (multiple) choice_leaves else choice_leaves[[1L]]
  }

  structure(
    list(
      id                 = id,
      column             = column,
      label              = label,
      choices            = choices,
      selected           = selected,
      multiple           = multiple,
      all_option         = all_option,
      search             = search,
      expand_level       = as.integer(expand_level),
      max_select         = max_select,
      max_select_counter = max_select_counter,
      multi_level        = isTRUE(multi_level),
      placeholder        = placeholder,
      optional           = isTRUE(optional)
    ),
    class = c(
      "phs_filter_select_tree", "phs_input_select_tree",
      "phs_filter_select", "phs_input_select",
      "phs_filter", "phs_input", "phs_descriptor"
    )
  )
}


# ==============================================================================
# phs_filter_select_search
# ==============================================================================

#' Search-first select filter (type-ahead combobox)
#'
#' Select filter optimised for very high option counts, forces search on.
#'
#' @inheritParams phs_filter_select
#' @param show_group_labels Logical. When \code{choices} is a named list of
#'   vectors, append the group label as a suffix on each result item.
#'   Default: \code{TRUE}.
#' @param min_chars Integer. Minimum characters typed before search results
#'   begin populating. Default: \code{1L}.
#' @param max_results Integer. Maximum number of search results displayed.
#'   Default: \code{50L}.
#'
#' @return A \code{phs_filter_select_search} descriptor.
#' @family filters
#' @export
phs_filter_select_search <- function(id = NULL, column, label,
                                     choices = NULL, data = NULL,
                                     selected = NULL,
                                     multiple = FALSE,
                                     all_option = NULL,
                                     show_group_labels = TRUE,
                                     min_chars = 1L,
                                     max_results = 50L,
                                     placeholder = "Search...",
                                     optional = FALSE) {
  if (!is.null(choices) && .is_tree_shape(choices)) {
    stop(
      "phs_filter_select_search() does not accept hierarchical choices. ",
      "Use phs_filter_select_tree() for tree-shaped data.",
      call. = FALSE
    )
  }
  validate_string(column, "column")
  validate_string(label, "label")
  id <- resolve_descriptor_id(id, label)
  validate_logical(multiple, "multiple")
  validate_logical(show_group_labels, "show_group_labels")
  validate_numeric(as.numeric(min_chars), "min_chars", min = 0)
  validate_numeric(as.numeric(max_results), "max_results", min = 1)
  validate_string(placeholder, "placeholder", allow_null = TRUE)
  if (!is.null(all_option)) validate_string(all_option, "all_option")

  if (!isTRUE(multiple)) all_option <- NULL

  if (is.null(choices)) {
    if (!is.data.frame(data)) {
      stop("'data' must be a data frame", call. = FALSE)
    }
    if (!column %in% names(data)) {
      stop(sprintf("Column '%s' not found in 'data'", column),
        call. = FALSE
      )
    }
    choices <- sort(unique(stats::na.omit(data[[column]])))
  }

  choice_leaves <- .flat_choice_leaves(choices)
  if (is.null(selected)) {
    selected <- if (multiple) choice_leaves else choice_leaves[[1L]]
  }

  structure(
    list(
      id                = id,
      column            = column,
      label             = label,
      choices           = choices,
      selected          = selected,
      multiple          = multiple,
      all_option        = all_option,
      search            = TRUE,
      placeholder       = placeholder,
      optional          = isTRUE(optional),
      show_group_labels = isTRUE(show_group_labels),
      min_chars         = as.integer(min_chars),
      max_results       = as.integer(max_results)
    ),
    class = c(
      "phs_filter_select_search", "phs_input_select_search",
      "phs_filter_select", "phs_input_select",
      "phs_filter", "phs_input", "phs_descriptor"
    )
  )
}


# ==============================================================================
# phs_filter_select_scoped
# ==============================================================================

#' Long-format lookup spec for \code{phs_filter_select_scoped}
#'
#' @description
#' Adapter that lets a long-format lookup table (one row per
#' \code{(level, value)} pair) be used as the \code{levels} argument of
#' \code{\link{phs_filter_select_scoped}()}. Wide-format record-level
#' data is the primary descriptor shape so this helper is secondary
#' for reference / lookup tables.
#'
#' @param level_column Character. Column in the descriptor's \code{data}
#'   that holds the level identifier on each row (e.g. \code{"area_type"}).
#' @param value_column Character. Column that holds the selectable value
#'   on each row (e.g. \code{"area_name"}).
#' @param level_order Character vector or \code{NULL}. Order in which the
#'   levels appear in the level dropdown. Defaults to first-appearance
#'   order in the descriptor's \code{data}.
#'
#' @return An S3 object of class \code{"phs_scoped_lookup"} that
#'   \code{phs_filter_select_scoped()} recognises as a long-format spec.
#'
#' @examples
#' \dontrun{
#' phs_filter_select_scoped(
#'   label = "Area",
#'   data = geography_lookup,
#'   levels = phs_scoped_lookup(
#'     level_column = "area_type",
#'     value_column = "area_name"
#'   )
#' )
#' }
#'
#' @seealso \code{\link{phs_filter_select_scoped}()}
#' @family filters
#' @export
phs_scoped_lookup <- function(level_column, value_column, level_order = NULL) {
  validate_string(level_column, "level_column")
  validate_string(value_column, "value_column")
  if (!is.null(level_order)) {
    if (!is.character(level_order) || length(level_order) == 0L) {
      stop("`level_order` must be a non-empty character vector or NULL",
        call. = FALSE
      )
    }
  }
  structure(
    list(
      level_column = level_column,
      value_column = value_column,
      level_order  = level_order
    ),
    class = "phs_scoped_lookup"
  )
}


# Internal: normalise the descriptor's `levels` argument + `data` into a
# uniform representation downstream code can consume. Returns a list:
#
#   mode          "records" | "lookup"
#   levels        named character vector: label -> column-in-data
#   level_choices character vector list keyed by level label
#   level_column  for lookup mode: the column holding the level value,
#                 for records mode: NULL (each level has its own column)
#   value_column  for lookup mode: shorthand for the value column,
#                 for records mode: NULL
#
.normalise_scoped_levels <- function(levels, data) {
  if (!is.data.frame(data)) {
    stop("`data` must be a data frame", call. = FALSE)
  }

  # ------------------------------------------------------------------
  # Mode B: long-format lookup spec (phs_scoped_lookup)
  # ------------------------------------------------------------------
  if (inherits(levels, "phs_scoped_lookup")) {
    lc <- levels$level_column
    vc <- levels$value_column
    if (!lc %in% names(data)) {
      stop(sprintf("phs_scoped_lookup: column '%s' not found in `data`", lc),
        call. = FALSE
      )
    }
    if (!vc %in% names(data)) {
      stop(sprintf("phs_scoped_lookup: column '%s' not found in `data`", vc),
        call. = FALSE
      )
    }
    data[[lc]] <- as.character(data[[lc]])
    data[[vc]] <- as.character(data[[vc]])

    # Derive level order: explicit `level_order` if given, else
    # first-appearance order in the data.
    discovered <- unique(stats::na.omit(data[[lc]]))
    level_labels <- if (is.null(levels$level_order)) {
      discovered
    } else {
      missing <- setdiff(levels$level_order, discovered)
      if (length(missing) > 0L) {
        stop(sprintf(
          "phs_scoped_lookup: level_order entries not found in data[[%s]]: %s",
          lc, paste(sprintf('"%s"', missing), collapse = ", ")
        ), call. = FALSE)
      }
      levels$level_order
    }

    level_choices <- stats::setNames(
      lapply(level_labels, function(L) {
        sort(unique(stats::na.omit(data[[vc]][data[[lc]] == L])))
      }),
      level_labels
    )

    return(list(
      mode          = "lookup",
      data          = data,
      levels        = stats::setNames(rep(vc, length(level_labels)), level_labels),
      level_choices = level_choices,
      level_column  = lc,
      value_column  = vc
    ))
  }

  # ------------------------------------------------------------------
  # Mode A: wide-format records (named character vector)
  # ------------------------------------------------------------------
  if (!is.character(levels) || is.null(names(levels)) ||
    any(!nzchar(names(levels))) || length(levels) == 0L) {
    stop(
      "`levels` must be either:\n",
      "  - a non-empty named character vector mapping level labels to ",
      "columns in `data`, e.g.\n",
      "    c(\"Health Board\" = \"hb_name\", \"HSCP\" = \"hscp\"); or\n",
      "  - a phs_scoped_lookup() spec for long-format lookup tables.",
      call. = FALSE
    )
  }
  missing_cols <- setdiff(unname(levels), names(data))
  if (length(missing_cols) > 0L) {
    stop(sprintf(
      "Columns referenced by `levels` are not present in `data`: %s",
      paste(sprintf('"%s"', missing_cols), collapse = ", ")
    ), call. = FALSE)
  }

  level_labels <- names(levels)
  level_choices <- stats::setNames(
    lapply(level_labels, function(L) {
      col <- levels[[L]]
      sort(unique(stats::na.omit(as.character(data[[col]]))))
    }),
    level_labels
  )

  list(
    mode          = "records",
    data          = data,
    levels        = levels,
    level_choices = level_choices,
    level_column  = NULL,
    value_column  = NULL
  )
}


#' Scoped (compound) select filter
#'
#' A compound select for any data shaped as a group + item-within-group:
#' the user first picks a \emph{level} (the grouping dimension - e.g.
#' geography hierarchy levels, time granularities, organisational tiers)
#' and then a specific value within that level. Renders as a single
#' \code{<fieldset>} with two horizontally-connected dropdowns and an
#' arrow connector. The framework owns the relationship between the two
#' controls so app producers don't have to wire cascading filters
#' themselves.
#'
#' The descriptor accepts data in either of two natural shapes (record or lookup)
#'
#' \describe{
#'   \item{Wide-format records (primary)}{Pass record-level data with one
#'     column per level. \code{levels} is a named character vector
#'     mapping each level's display label to its column in \code{data}:
#'     \preformatted{
#'     levels = c(
#'       "Health Board" = "hb_name",
#'       "HSCP"         = "hscp",
#'       "GP Practice"  = "gp_practice_name"
#'     )}
#'     Level order in the dropdown is the order in \code{levels}.}
#'   \item{Long-format lookup}{Pass a reference / lookup table with one
#'     row per \code{(level, value)} pair. Wrap the column references in
#'     \code{\link{phs_scoped_lookup}()}:
#'     \preformatted{
#'     levels = phs_scoped_lookup(
#'       level_column = "area_type",
#'       value_column = "area_name"
#'     )}
#'     Level order is the order levels first appear in the data, or set
#'     it explicitly via \code{phs_scoped_lookup(level_order = ...)}.}
#' }
#'
#' Both shapes produce the same scoped slot:
#' \code{list(level, value)} written to \code{session$userData} via the
#' selection model. Downstream components read it identically.
#'
#' @param label Character. The accessible name of the compound control.
#'   When \code{level_label} and \code{value_label} are both \code{NULL}
#'   (the default), \code{label} renders as the visible \code{<legend>}.
#'   When per-input labels are provided, \code{label} is kept as the
#'   fieldset's screen-reader-only legend.
#' @param data A data frame. May be record-level (wide-format) or a
#'   reference / lookup table (long-format) - the shape of \code{levels}
#'   tells the descriptor which.
#' @param levels Either a non-empty named character vector mapping level
#'   labels to columns in \code{data} (wide-format), or the return value
#'   of \code{\link{phs_scoped_lookup}()} (long-format).
#' @param id Character or \code{NULL}. The slot id. When \code{NULL},
#'   auto-generated from \code{label}.
#' @param top_level Character or \code{NULL}. When set, prepends a
#'   synthesised level to the level dropdown (e.g. \code{"Scotland"} as
#'   a single rollup above the actual hierarchy). The level has no
#'   real values, picking it resolves to the no-row-restriction state
#'   (slot value \code{NULL}). Default: \code{NULL} (no top level).
#' @param all_label Character. The label for the aggregate entry that's
#'   automatically present at every level. Selecting it sets the slot's
#'   \code{value} to \code{NULL} (\dQuote{no row restriction at this
#'   level}). Default: \code{"All"}.
#' @param selected_level Character or \code{NULL}. The initial level
#'   selection. Defaults to \code{top_level} when set, otherwise to the
#'   first entry of \code{levels}.
#' @param selected_value Character or \code{NULL}. The initial value
#'   selection. \code{NULL} resolves to \code{all_label}. Must be a real
#'   value at \code{selected_level} if provided.
#' @param level_label Character or \code{NULL}. Per-input label rendered
#'   above the level dropdown. When set, the fieldset's visible legend
#'   is suppressed (it remains available to screen readers). Default:
#'   \code{NULL}. Must be set with \code{value_label} or neither.
#' @param value_label Character or \code{NULL}. Per-input label rendered
#'   above the value dropdown. Same pairing rule as \code{level_label}.
#' @param multiple Logical. Allow multi-value selection at the chosen
#'   level. Default: \code{FALSE}.
#' @param search Logical. Show a search box on the value dropdown. The
#'   level dropdown is always plain. Default: \code{TRUE}.
#' @param scope Character. \code{"global"} or \code{"page"}. Default:
#'   \code{"global"}.
#' @param optional Logical. Hide until the user adds it via the panel's
#'   \dQuote{Edit filters} affordance. Default: \code{FALSE}.
#'
#' @return A \code{phs_filter_select_scoped} descriptor. Writes a
#'   \code{scoped} slot of shape \code{list(level, value)} to
#'   \code{session$userData} via the selection model.
#'
#' @examples
#' \dontrun{
#' # Wide-format records (primary model).
#' practice_records <- data.frame(
#'   hb_name         = rep("NHS Lothian", 3),
#'   hscp            = rep("Edinburgh", 3),
#'   gp_practice_id  = c("70123", "70124", "70125"),
#'   gp_practice_nm  = c("Sciennes", "Marchmont", "Tollcross"),
#'   admissions      = c(120, 80, 95)
#' )
#' phs_filter_select_scoped(
#'   label = "Area",
#'   data = practice_records,
#'   levels = c(
#'     "Health Board" = "hb_name",
#'     "HSCP"         = "hscp",
#'     "GP Practice"  = "gp_practice_nm"
#'   ),
#'   top_level = "Scotland"
#' )
#'
#' # Long-format lookup (secondary).
#' geography_lookup <- data.frame(
#'   area_type = c("Health Board", "Health Board", "HSCP"),
#'   area_name = c("NHS Lothian", "NHS Borders", "Edinburgh")
#' )
#' phs_filter_select_scoped(
#'   label = "Area",
#'   data = geography_lookup,
#'   levels = phs_scoped_lookup(
#'     level_column = "area_type",
#'     value_column = "area_name"
#'   ),
#'   top_level = "Scotland"
#' )
#' }
#'
#' @seealso \code{\link{phs_scoped_lookup}()}
#' @family filters
#' @export
phs_filter_select_scoped <- function(label,
                                     data,
                                     levels,
                                     id = NULL,
                                     top_level = NULL,
                                     all_label = "All",
                                     selected_level = NULL,
                                     selected_value = NULL,
                                     level_label = NULL,
                                     value_label = NULL,
                                     multiple = FALSE,
                                     search = TRUE,
                                     scope = "global",
                                     optional = FALSE) {
  validate_string(label, "label")
  id <- resolve_descriptor_id(id, label)
  validate_string(all_label, "all_label")
  validate_string(top_level, "top_level", allow_null = TRUE)
  validate_string(level_label, "level_label", allow_null = TRUE)
  validate_string(value_label, "value_label", allow_null = TRUE)
  validate_logical(multiple, "multiple")
  validate_logical(search, "search")

  # Pair rule: level_label + value_label go together or neither.
  if (is.null(level_label) != is.null(value_label)) {
    stop(
      "`level_label` and `value_label` must be set together, or neither.\n",
      "Set both for per-input labels, or omit both to render `label` as ",
      "the fieldset legend.",
      call. = FALSE
    )
  }

  scope <- match.arg(scope, c("global", "page"))

  # Normalise levels + data into the internal shape (mode, level_choices,
  # apply targets). Errors clearly if the shape is wrong.
  norm <- .normalise_scoped_levels(levels, data)

  level_labels <- names(norm$level_choices)

  # Synthesised top level (if any) is prepended to the level dropdown
  # and carries an empty value-choice list. Picking it resolves to
  # value = NULL (no row restriction) via the existing aggregate path.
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

  # selected_level: defaults to top_level (if set) else first real level.
  if (is.null(selected_level)) {
    selected_level <- level_labels[[1L]]
  } else if (!selected_level %in% level_labels) {
    stop(sprintf(
      "`selected_level` '%s' is not one of the declared levels (%s)",
      selected_level, paste(level_labels, collapse = ", ")
    ), call. = FALSE)
  }

  initial_values <- norm$level_choices[[selected_level]]
  if (is.null(selected_value)) {
    # Default to the all_label entry, except when the level has real
    # values and we don't intend to surface an aggregate (rare). The
    # renderer also auto-falls-back to all_label when the level has zero
    # real values, so leaving NULL here is always safe.
    selected_value <- NULL
  } else if (!selected_value %in% initial_values) {
    stop(sprintf(
      "`selected_value` '%s' is not present in data for level '%s'",
      selected_value, selected_level
    ), call. = FALSE)
  }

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
      scope          = scope,
      optional       = isTRUE(optional)
    ),
    class = c(
      "phs_filter_select_scoped", "phs_input_select_scoped",
      "phs_filter", "phs_input", "phs_descriptor"
    )
  )
}


# ==============================================================================
# phs_filter_range
# ==============================================================================

#' Range filter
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
#' @family filters
#' @export
phs_filter_range <- function(id = NULL, column, label,
                             min, max,
                             value = c(min, max),
                             step = 1, optional = FALSE) {
  validate_string(column, "column")
  validate_string(label, "label")
  id <- resolve_descriptor_id(id, label)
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
    class = c(
      "phs_filter_range", "phs_input_range",
      "phs_filter", "phs_input", "phs_descriptor"
    )
  )
}


# ==============================================================================
# phs_filter_range_date
# ==============================================================================

#' Date range filter
#'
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
#' @return A \code{phs_filter_range_date} descriptor.
#'
#' @examples
#' \dontrun{
#' phs_filter_range_date(
#'   id = "admission_dates",
#'   column = "Admission_Date",
#'   label = "Admission Date Range",
#'   start = as.Date("2020-01-01"),
#'   end = as.Date("2024-12-31")
#' )
#'
#' # Using character dates (auto-converted)
#' phs_filter_range_date(
#'   id = "dates",
#'   column = "Date",
#'   label = "Date Range",
#'   start = "2020-01-01",
#'   end = "2024-12-31"
#' )
#' }
#'
#' @family filters
#' @export
phs_filter_range_date <- function(id = NULL, column, label,
                                  start, end,
                                  value = c(start, end),
                                  optional = FALSE) {
  validate_string(column, "column")
  validate_string(label, "label")
  id <- resolve_descriptor_id(id, label)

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
    class = c(
      "phs_filter_range_date", "phs_input_range_date",
      "phs_filter", "phs_input", "phs_descriptor"
    )
  )
}


# ==============================================================================
# phs_filter_custom
# ==============================================================================

#' Custom filter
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
#'   \code{function(df, value)}. Receives the data frame and the current
#'   filter value, and returns the filtered data frame. Must cope with a
#'   data frame that already has zero rows, because filters run one
#'   after another and an earlier filter may have already narrowed the
#'   data down to nothing. The value reaches \code{filter_func} exactly as
#'   the browser sent it, so the function must validate whatever shape it
#'   relies on.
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
#'       "Show only high readmission rates (>10%)",
#'       value = FALSE
#'     )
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
#'       value = as.Date("2020-01-01")
#'     )
#'   },
#'   filter_func = function(df, value) {
#'     if (is.null(value)) {
#'       return(df)
#'     }
#'     df[df$AdmissionDate >= value, ]
#'   },
#'   reset_func = function(session, value) {
#'     shiny::updateDateInput(session, "since", value = value)
#'   }
#' )
#' }
#'
#' @family filters
#' @export
phs_filter_custom <- function(id = NULL, label, ui, filter_func,
                              column = NULL, default_value = FALSE,
                              reset_func = NULL,
                              optional = FALSE, summary_fn = NULL) {
  validate_string(label, "label")
  id <- resolve_descriptor_id(id, label)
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

#' Switch control
#'
#' @description
#' Creates a segmented switch control for toggling between named options -
#' for example switching between "Counts" and "Rates" metrics. Unlike
#' filters, a switch does not remove rows from data; it signals a change in
#' \emph{how} data is displayed.
#'
#' Switch values are stored in \code{session$userData} under a key derived
#' from the page scope and switch ID. Use \code{\link{phs_get_switch_value}()} to
#' read the current value inside \code{render_func} or custom server code.
#'
#' A \code{phs_switch} is placed inside \code{\link{phs_control_panel}()},
#' alongside any filter descriptors.
#'
#' @param id Character. Switch input ID (unique within page).
#' @param label Character. Label displayed above the switch buttons.
#' @param choices Named or unnamed character vector of option values.
#'   When named, names are shown to users and values are stored/returned
#'   by \code{phs_get_switch_value()}.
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
#'     metric <- phs_get_switch_value("metric") %||% "counts"
#'     col <- if (metric == "counts") "Admissions" else "Rate"
#'     barplot(data[[col]], names.arg = data[["Year"]])
#'   },
#'   data = hospital_data
#' )
#' }
#'
#' @seealso \code{\link{phs_control_panel}()}, \code{\link{phs_get_switch_value}()}
#'
#' @family filters
#' @export
phs_switch <- function(id = NULL, label, choices,
                       selected = NULL,
                       optional = FALSE) {
  validate_string(label, "label")
  id <- resolve_descriptor_id(id, label)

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
