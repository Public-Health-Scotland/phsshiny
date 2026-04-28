#' Filter Application Utilities
#'
#' @description
#' Internal helper functions for applying page filters to data.
#' Used by tables, charts, and KPIs to automatically respect active filters.
#'
#' @name filter-utils
#' @keywords internal
NULL


#' Build the \code{session$userData} key for a filter
#'
#' @description
#' All filter values are stored on \code{session$userData} under a key of
#' the form \code{<prefix><id>}. The prefix encodes the scope:
#' \itemize{
#'   \item Page-scoped filters: \code{"<page_id>_filter_"}
#'   \item Component-scoped filters: \code{"<component_id>_filter_"}
#'   \item Global filters: \code{"global_filter_"}
#' }
#'
#' The control panel materialiser sets \code{context$filter_prefix} to the
#' resolved prefix so descendant filter materialisers don't have to recompute
#' it. When that context is missing (legacy callers, isolated tests) we fall
#' back to \code{<page_id>_filter_}, defaulting to \code{global_filter_}
#' if no \code{page_id} is set either.
#'
#' Centralising the format here means a future scope change (e.g. a new
#' \code{section_filter_} prefix) only edits one site.
#'
#' @param id Character. The filter id (without prefix).
#' @param context Materialise context list. Read keys: \code{filter_prefix},
#'   \code{page_id}.
#'
#' @return Character. The full \code{session$userData} key.
#' @keywords internal
make_filter_key <- function(id, context) {
  prefix <- context$filter_prefix %||%
    paste0(context$page_id %||% "global", "_filter_")
  paste0(prefix, id)
}


#' Build the server function for a filter-aware data component
#'
#' @description
#' Factory that returns the \code{function(input, output, session)} server
#' body shared by every data-rendering component (\code{phs_kpi},
#' \code{phs_table}, \code{phs_chart}). Each component used to inline the
#' same five-step scaffold:
#' \enumerate{
#'   \item Stash the page id on \code{session$userData} so
#'         \code{phs_get_data()} and \code{get_active_filters()} can find it
#'         from \code{phs_custom()} server bodies on the same page.
#'   \item Run the component's inline control-panel module (when present),
#'         which registers the panel's filter / switch reactives.
#'   \item Build a filtered-data reactive via
#'         \code{make_filtered_reactive(x$data, x$filters, context_comp)}.
#'   \item Wire a filter-caption \code{renderUI} when the component opts
#'         into any filters and supplies a \code{caption_id}.
#'   \item Run the type-specific render body (DT::renderDT,
#'         plotly::renderPlotly, shiny::renderText, ...).
#' }
#' Steps 1 - 4 are identical across the three callers. This factory owns
#' them; the caller supplies step 5 via the \code{render_body} callback.
#'
#' @param x The descriptor (\code{phs_kpi}, \code{phs_table}, \code{phs_chart}).
#'   Must carry \code{$data}, \code{$filters}, \code{$page_id} as relevant.
#' @param component_id Character. The bare component id (no namespace prefix)
#'   used to scope the inline panel module. Same id is passed to
#'   \code{shiny::moduleServer()}.
#' @param context_comp The materialise context list, augmented with
#'   \code{component_id} when an inline panel exists. Read keys: \code{page_id},
#'   \code{filter_descriptors}.
#' @param panel_result The materialised inline control panel (a
#'   \code{list(ui, server)}), or \code{NULL} when no panel is attached.
#' @param caption_id Character or \code{NULL}. Bare output id for the
#'   filter-state caption block. Pass \code{NULL} to skip caption wiring
#'   (used by KPIs which don't render a caption).
#' @param render_body Function with signature
#'   \code{function(input, output, session, get_data)}. \code{get_data} is
#'   either a reactive returning the filtered data frame, or \code{NULL} when
#'   the descriptor has no \code{$data} (e.g. plot-only chart).
#'
#' @return A \code{function(input, output, session)} ready to attach to the
#'   materialised result.
#' @keywords internal
build_data_component_server <- function(x,
                                        component_id,
                                        context_comp,
                                        panel_result,
                                        caption_id = NULL,
                                        render_body) {
  function(input, output, session) {
    # Page id surface: lets phs_custom() server functions on the same page
    # call phs_get_data() / get_active_filters() without needing the
    # internal key format.
    if (!is.null(session)) {
      session$userData[["phs_page_id"]] <- context_comp$page_id
    }

    # Inline control panel: run in a nested module scoped to this component
    # so its inputs are namespaced under {parent_ns}/{component_id}.
    # session$userData is shared across module levels, so the panel's filter
    # reactives are visible to the outer page server.
    if (!is.null(panel_result) && !is.null(panel_result$server)) {
      shiny::moduleServer(component_id, panel_result$server)
    }

    # Filtered-data reactive. NULL when the descriptor opts out of data
    # (e.g. a chart whose render_func draws from a fixed source). The
    # factory inside make_filtered_reactive already handles
    # functions / data frames / NULL data inputs.
    get_data <- if (!is.null(x$data)) {
      make_filtered_reactive(x$data, x$filters, context_comp)(session)
    } else {
      NULL
    }

    # Filter caption: visible summary of which filters are active. Wired
    # here only when the caller passed both a caption slot id AND the
    # component opts into the filter system. The renderUI is forced to
    # update even when its tab is hidden so a freshly-revealed tab shows
    # the current state immediately.
    if (!is.null(caption_id) && !is.null(x$filters)) {
      caption_r <- build_component_filter_caption(
        session            = session,
        page_id            = context_comp$page_id,
        component_filters  = x$filters,
        filter_descriptors = context_comp$filter_descriptors %||% list(),
        data_r             = get_data
      )
      output[[caption_id]] <- shiny::renderUI({ caption_r() })
      if (inherits(output, "shinyoutput")) {
        shiny::outputOptions(output, caption_id, suspendWhenHidden = FALSE)
      }
    }

    # Type-specific rendering: caller decides which renderXxx to use and
    # which output ids to populate. Receives the get_data reactive (may be
    # NULL for data-less components) so it can guard render bodies.
    render_body(input, output, session, get_data)
  }
}


# ==============================================================================
# Filter descriptor predicates and spec construction
# ==============================================================================
# Pure functions over filter descriptors and raw input values. No reactive
# context, no Shiny session - safe to call from any layer (materialisers,
# tests, batch managers).

# TRUE when the filter value represents "no filter" (all data passes through).
filter_is_at_default <- function(filter, val) {
  if (is.null(val) || length(val) == 0L) return(TRUE)

  if (inherits(filter, "phs_filter_select")) {
    if (!is.null(filter$all_option)) return(PHS_FILTER_ALL_SENTINEL %in% val)
    return(setequal(val, filter$selected))
  }
  if (inherits(filter, "phs_filter_range")) {
    return(val[1] <= filter$min && val[2] >= filter$max)
  }
  if (inherits(filter, "phs_filter_date_range")) {
    return(as.Date(val[1]) <= filter$start && as.Date(val[2]) >= filter$end)
  }
  if (inherits(filter, "phs_filter_custom")) {
    return(identical(val, filter$default_value) || identical(val, FALSE))
  }
  FALSE
}


# Build a filter spec, or NULL when the value is at the default state.
build_filter_spec <- function(filter, val) {
  if (filter_is_at_default(filter, val)) return(NULL)

  if (inherits(filter, "phs_filter_select")) {
    list(id = filter$id, column = filter$column,
         operator = if (filter$multiple) "%in%" else "==", value = val)
  } else if (inherits(filter, "phs_filter_range")) {
    list(id = filter$id, column = filter$column, operator = "between", value = val)
  } else if (inherits(filter, "phs_filter_date_range")) {
    if (length(val) != 2L) return(NULL)
    list(id = filter$id, column = filter$column, operator = "date_between", value = val)
  } else if (inherits(filter, "phs_filter_custom")) {
    list(id = filter$id, column = filter$column, operator = "custom",
         value = val, filter_func = filter$filter_func)
  } else {
    NULL
  }
}


# Get the descriptor's default input value.
get_default_input_value <- function(filter) {
  if (inherits(filter, "phs_filter_select"))     return(filter$selected)
  if (inherits(filter, "phs_filter_range"))      return(filter$value)
  if (inherits(filter, "phs_filter_date_range")) return(filter$value)
  if (inherits(filter, "phs_filter_custom"))     return(filter$default_value %||% FALSE)
  NULL
}


# Read the current raw input value for a filter, accounting for type-shape:
# - phs_filter_range stores as two inputs: <id>_min and <id>_max
# - all other filters store under their bare id
# Returns NULL when the filter has no current value.
read_filter_input <- function(input, filter) {
  fid <- filter$id
  if (inherits(filter, "phs_filter_range")) {
    c(input[[paste0(fid, "_min")]], input[[paste0(fid, "_max")]])
  } else {
    input[[fid]]
  }
}


# Reset a single filter input to its default (or a supplied value).
# IDs are bare inside moduleServer - no namespace prefix needed.
reset_single_filter <- function(session, filter, val = NULL) {
  fid <- filter$id
  if (is.null(val)) val <- get_default_input_value(filter)

  if (inherits(filter, "phs_filter_select")) {
    # All select filters render via the .phs-tree-select custom binding
    # (regardless of choices shape - flat / grouped / tree all unify on it).
    # The binding expects a JSON array under `value`; NULL means no value.
    reset_val <- if (is.null(val) || length(val) == 0L) list() else as.list(as.character(val))
    session$sendInputMessage(fid, list(value = reset_val))
  } else if (inherits(filter, "phs_filter_range")) {
    shiny::updateNumericInput(session, paste0(fid, "_min"), value = val[1])
    shiny::updateNumericInput(session, paste0(fid, "_max"), value = val[2])
  } else if (inherits(filter, "phs_filter_date_range")) {
    shiny::updateDateRangeInput(session, fid, start = val[1], end = val[2])
  } else if (inherits(filter, "phs_filter_custom")) {
    dv <- val %||% filter$default_value %||% FALSE
    if (is.logical(dv) && length(dv) == 1L) {
      shiny::updateCheckboxInput(session, fid, value = dv)
    } else if (is.numeric(dv)) {
      shiny::updateNumericInput(session, fid, value = dv)
    } else if (is.character(dv) && length(dv) == 1L) {
      shiny::updateTextInput(session, fid, value = dv)
    } else if (is.character(dv)) {
      shiny::updateSelectInput(session, fid, selected = dv)
    }
  }
}


# Extract the raw input value from a filter spec (or the descriptor default).
# Used by init observers in materialise_filters.R to restore global filter
# inputs when the user navigates to a page.
spec_to_input_value <- function(spec, filter) {
  if (is.null(spec)) return(get_default_input_value(filter))
  switch(class(filter)[1],
    phs_filter_select     = spec$value,
    phs_filter_range      = spec$value,
    phs_filter_date_range = spec$value,
    phs_filter_custom     = spec$value,
    get_default_input_value(filter)
  )
}


#' Apply Page Filters to Data
#'
#' @description
#' Applies all active filters to a dataframe in scope order: global filters
#' first, then page-level filters (AND logic). Used internally by
#' \code{phs_table()}, \code{phs_chart()}, and \code{phs_kpi()} to
#' automatically filter data based on filter state.
#'
#' @param df Data frame to filter.
#' @param session Shiny session object.
#' @param filters Character vector of filter IDs to apply, or \code{NULL}
#'   to apply all filters. Default: \code{NULL} (all filters).
#' @param page_id Character. The page ID to scope filter reads. If \code{NULL},
#'   uses global filter scope (backward compatibility). Default: \code{NULL}.
#'
#' @return Filtered data frame.
#'
#' @keywords internal
apply_page_filters <- function(df, session, filters = NULL, page_id = NULL) {
  if (is.null(df) || !is.data.frame(df)) {
    return(df)
  }

  if (nrow(df) == 0) {
    return(df)  # Empty dataframe, nothing to filter
  }

  all_keys <- names(session$userData)

  # Collect keys in scope order: global first, then page
  # This ensures global constraints are applied before page constraints
  global_keys <- all_keys[startsWith(all_keys, "global_filter_")]

  page_prefix <- if (!is.null(page_id)) {
    paste0(page_id, "_filter_")
  } else {
    "filter_"  # Fallback for backward compatibility
  }
  page_keys <- all_keys[startsWith(all_keys, page_prefix)]

  filter_keys <- c(global_keys, page_keys)

  if (length(filter_keys) == 0) {
    return(df)  # No filters active
  }

  # Filter to requested filter IDs only (check both global and page prefixes)
  if (!is.null(filters)) {
    requested_keys <- c(
      paste0("global_filter_", filters),
      paste0(page_prefix, filters)
    )
    filter_keys <- intersect(filter_keys, requested_keys)

    if (length(filter_keys) == 0) {
      return(df)  # None of the requested filters are active
    }
  }

  # Apply each filter sequentially (additive AND logic)
  for (key in filter_keys) {
    filter_reactive <- session$userData[[key]]

    if (!is.function(filter_reactive)) {
      next  # Skip non-reactive entries
    }

    filter_spec <- tryCatch(
      filter_reactive(),
      error = function(e) {
        warning(
          sprintf("Failed to get filter value for '%s': %s", key, e$message),
          call. = FALSE
        )
        NULL
      }
    )

    if (is.null(filter_spec)) {
      next  # Filter disabled (NULL = "All" selected) or errored
    }

    # Apply this filter, skipping gracefully if column is absent
    df <- tryCatch(
      apply_single_filter(df, filter_spec),
      error = function(e) {
        warning(
          sprintf(
            "Filter '%s' not applied to component \u2014 column '%s' not in dataset: %s",
            filter_spec$id,
            filter_spec$column %||% "(unknown)",
            e$message
          ),
          call. = FALSE
        )
        df  # Return unfiltered rather than crashing
      }
    )
  }

  df
}


#' Apply Single Filter to Data
#'
#' @description
#' Applies a single filter specification to a dataframe.
#' Handles different filter operators (==, %in%, between, etc.).
#'
#' @param df Data frame to filter.
#' @param filter_spec List with elements:
#'   \code{id} (filter ID),
#'   \code{column} (column name),
#'   \code{operator} (filter operator),
#'   \code{value} (filter value).
#'
#' @return Filtered data frame.
#'
#' @keywords internal
apply_single_filter <- function(df, filter_spec) {
  column <- filter_spec$column
  operator <- filter_spec$operator
  value <- filter_spec$value

  # Custom filters manage their own column logic (column may be NULL)
  if (operator != "custom") {
    if (is.null(column) || !column %in% names(df)) {
      stop(
        sprintf(
          "Column '%s' not found in data. Available columns: %s",
          column %||% "(NULL)",
          paste(names(df), collapse = ", ")
        ),
        call. = FALSE
      )
    }
  }

  # Apply filter based on operator
  # All operators exclude rows where the filter column is NA
  switch(
    operator,

    # Equality (single value)
    "==" = {
      mask <- !is.na(df[[column]]) & df[[column]] == value
      df[mask, , drop = FALSE]
    },

    # Membership (multiple values)
    "%in%" = {
      if (length(value) == 0) {
        return(df[FALSE, , drop = FALSE])  # No values selected = empty result
      }
      df[df[[column]] %in% value, , drop = FALSE]
    },

    # Numeric range
    "between" = {
      if (length(value) != 2) {
        stop("'between' operator requires value of length 2", call. = FALSE)
      }
      mask <- !is.na(df[[column]]) &
        df[[column]] >= value[1] & df[[column]] <= value[2]
      df[mask, , drop = FALSE]
    },

    # Date range
    "date_between" = {
      if (length(value) != 2) {
        stop("'date_between' operator requires value of length 2", call. = FALSE)
      }
      col_dates <- as.Date(df[[column]])
      val_dates <- as.Date(value)
      mask <- !is.na(col_dates) &
        col_dates >= val_dates[1] & col_dates <= val_dates[2]
      df[mask, , drop = FALSE]
    },

    # Custom filter function
    "custom" = {
      if (!is.function(filter_spec$filter_func)) {
        stop("Custom filter must provide filter_func", call. = FALSE)
      }
      filter_spec$filter_func(df, value)
    },

    # Unknown operator
    stop(
      sprintf("Unknown filter operator: '%s'", operator),
      call. = FALSE
    )
  )
}


#' Get Active Filter Values
#'
#' @description
#' Retrieves current values of all active filters for a page.
#' Returns both global-scope and page-scope active filter values.
#' Useful for custom server logic that needs to access filter state.
#'
#' @param session Shiny session object.
#' @param page_id Character or \code{NULL}. The page ID to scope filter reads.
#'   If \code{NULL}, returns only global-scope filters. Default: \code{NULL}.
#'
#' @return Named list of filter values (filter ID -> value).
#'
#' @examples
#' \dontrun{
#' # In server function
#' server <- function(input, output, session) {
#'   active_filters <- get_active_filters(session, page_id = "summary")
#'   # active_filters = list(board = "NHS Lothian", year_range = c(2021, 2023))
#' }
#' }
#'
#' @export
get_active_filters <- function(session, page_id = NULL) {
  all_keys <- names(session$userData)

  # Always include global-scope filters
  filter_keys <- grep("^global_filter_", all_keys, value = TRUE)

  # Also include page-scope filters when page_id is supplied
  if (!is.null(page_id)) {
    page_keys   <- grep(paste0("^", page_id, "_filter_"), all_keys, value = TRUE)
    filter_keys <- c(filter_keys, page_keys)
  }

  filters <- list()
  for (key in filter_keys) {
    filter_reactive <- session$userData[[key]]

    if (is.function(filter_reactive)) {
      filter_spec <- tryCatch(
        filter_reactive(),
        error = function(e) NULL
      )

      if (!is.null(filter_spec)) {
        filters[[filter_spec$id]] <- filter_spec$value
      }
    }
  }

  filters
}




#' Get All Active Filter Keys (All Scopes)
#'
#' @description
#' Returns the \code{session$userData} keys for all active filters in scope
#' order: global -> page -> section. Used by filter bars to collect parent-scope
#' context when building modal header summaries.
#'
#' @param session Shiny session object.
#' @param page_id Character. The current page ID.
#' @param section_id Character or \code{NULL}. The current section ID.
#'   If \code{NULL}, section-scope keys are excluded.
#'
#' @return Character vector of \code{session$userData} keys.
#'
#' @keywords internal
get_all_active_filters <- function(session, page_id, section_id = NULL) {
  all_keys <- names(session$userData)

  global_keys <- grep("^global_filter_", all_keys, value = TRUE)
  page_keys   <- grep(paste0("^", page_id, "_filter_"), all_keys, value = TRUE)

  section_keys <- if (!is.null(section_id)) {
    grep(
      paste0("^", page_id, "_", section_id, "_filter_"),
      all_keys,
      value = TRUE
    )
  } else {
    character(0)
  }

  c(global_keys, page_keys, section_keys)
}


#' Apply Component-Level Filters to Data
#'
#' @description
#' Applies filters from a component's own inline panel (scope = "component").
#' These filters are stored with a \code{{component_id}_filter_*} key prefix
#' in \code{session$userData}, keeping them isolated from page-level filters.
#' Called after \code{apply_page_filters()} so component filters compose
#' with (rather than replace) the page-level filter results.
#'
#' @param df Data frame to filter.
#' @param session Shiny session object.
#' @param component_id Character. The component's unique ID (e.g.
#'   \code{"comp_p1s1t1"}), used as the key prefix.
#'
#' @return Filtered data frame.
#'
#' @keywords internal
apply_component_filters <- function(df, session, component_id) {
  if (is.null(df) || !is.data.frame(df)) return(df)
  if (nrow(df) == 0L)                    return(df)

  prefix    <- paste0(component_id, "_filter_")
  all_keys  <- names(session$userData)
  comp_keys <- all_keys[startsWith(all_keys, prefix)]

  if (length(comp_keys) == 0L) return(df)

  for (key in comp_keys) {
    filter_reactive <- session$userData[[key]]
    if (!is.function(filter_reactive)) next

    filter_spec <- tryCatch(
      filter_reactive(),
      error = function(e) {
        warning(
          sprintf("Failed to read component filter '%s': %s", key, e$message),
          call. = FALSE
        )
        NULL
      }
    )
    if (is.null(filter_spec)) next

    df <- tryCatch(
      apply_single_filter(df, filter_spec),
      error = function(e) {
        warning(
          sprintf(
            "Component filter '%s' not applied \u2014 column '%s' not found: %s",
            filter_spec$id %||% key,
            filter_spec$column %||% "(unknown)",
            e$message
          ),
          call. = FALSE
        )
        df
      }
    )
  }

  df
}


#' Create a Filtered Data Reactive
#'
#' @description
#' Factory function that creates a Shiny reactive for filtered data.
#' Used by \code{materialise.phs_table()}, \code{materialise.phs_chart()},
#' and \code{materialise.phs_kpi()} to avoid code duplication.
#'
#' Applies filters in order: page/global filters first (controlled by the
#' \code{filters} argument), then component-level filters from the component's
#' own inline panel (when \code{context$component_id} is set).
#'
#' @param data Data frame or function returning a data frame.
#' @param filters \code{"all"} (apply all page filters), \code{NULL}
#'   (disable filtering), or character vector of specific filter IDs.
#' @param context Materialisation context containing \code{page_id} and
#'   optionally \code{component_id} (set when the component has an inline panel).
#'
#' @return A function that, when called inside a Shiny server with
#'   \code{session} available, returns a reactive expression yielding
#'   the filtered data frame.
#'
#' @keywords internal
make_filtered_reactive <- function(data, filters, context) {
  function(session) {
    shiny::reactive({
      df <- if (is.function(data)) data() else data

      # Apply page/global filters unless disabled
      if (!is.null(filters)) {
        filter_ids <- if (identical(filters, "all")) NULL else filters
        page_id    <- context$page_id
        df <- apply_page_filters(df, session, filters = filter_ids,
                                 page_id = page_id)
      }

      # Apply component-level filters (from inline panel, if present)
      if (!is.null(context$component_id)) {
        df <- apply_component_filters(df, session, context$component_id)
      }

      df
    })
  }
}


#' Get Filtered Data Reactive for Custom Components
#'
#' @description
#' Returns a Shiny reactive expression providing data filtered by the active
#' page-level filters. Intended for use inside \code{phs_custom()} server
#' functions, allowing custom chart or table components to participate in the
#' same filter system as \code{phs_chart()}, \code{phs_table()}, and
#' \code{phs_kpi()}.
#'
#' The framework automatically writes the current page ID into
#' \code{session$userData[["phs_page_id"]]} from every chart, table, and KPI
#' server function, so \code{page_id} does not need to be supplied manually
#' in most cases.
#'
#' @param data Data frame or function returning a data frame. The base dataset
#'   to filter. Can be a reactive-style function (e.g. \code{function() { ... }}).
#' @param session Shiny session object (the \code{session} argument inside your
#'   \code{phs_custom()} server function).
#' @param filters \code{"all"} (default) to apply all active page filters,
#'   \code{NULL} to return data unfiltered, or a character vector of specific
#'   filter IDs to apply.
#' @param page_id Character or \code{NULL}. The page ID used to scope filter
#'   reads. If \code{NULL} (default), the value is read automatically from
#'   \code{session$userData[["phs_page_id"]]}.
#'
#' @return A Shiny reactive expression returning a filtered data frame. Call
#'   it with \code{data_r()} inside a render function.
#'
#' @examples
#' \dontrun{
#' # Inside phs_custom() - wire up a plotly chart to page filters
#' phs_custom(
#'   ui = function(ns) plotly::plotlyOutput(ns("my_chart")),
#'   server = function(input, output, session) {
#'     data_r <- phs_get_data(hospital_data, session)
#'     output$my_chart <- plotly::renderPlotly({
#'       plotly::plot_ly(data_r(), x = ~Date, y = ~Count,
#'                       type = "scatter", mode = "lines")
#'     })
#'   }
#' )
#'
#' # Apply only specific page filters
#' phs_custom(
#'   ui = function(ns) leaflet::leafletOutput(ns("map")),
#'   server = function(input, output, session) {
#'     data_r <- phs_get_data(geo_data, session, filters = c("board"))
#'     output$map <- leaflet::renderLeaflet({
#'       leaflet::leaflet(data_r()) |> leaflet::addTiles()
#'     })
#'   }
#' )
#' }
#'
#' @seealso \code{\link{phs_custom}()}, \code{\link{get_active_filters}()}
#'
#' @export
phs_get_data <- function(data, session, filters = "all", page_id = NULL) {
  if (is.null(page_id)) {
    page_id <- session$userData[["phs_page_id"]]
  }
  context <- list(page_id = page_id)
  make_filtered_reactive(data, filters, context)(session)
}


#' Read a Switch Control Value
#'
#' @description
#' Reads the current value of a \code{\link{phs_switch}()} control from
#' within a reactive context, such as inside \code{render_func} of
#' \code{\link{phs_chart}()} or inside a \code{\link{phs_custom}()} server
#' function. The switch must have been declared in the same page's
#' \code{\link{phs_control_panel}()}.
#'
#' @param id Character. The switch ID (as passed to
#'   \code{\link{phs_switch}(id = ...)}).
#' @param session Shiny session object. Defaults to the current reactive
#'   domain, so it can usually be omitted inside reactive expressions.
#'
#' @return The currently selected switch value (character), or \code{NULL}
#'   if the switch has not yet been registered or the value is not available.
#'
#' @examples
#' \dontrun{
#' # Inside a chart render function - read a "metric" switch
#' phs_chart(
#'   render_func = function(data) {
#'     metric <- get_switch_value("metric") %||% "counts"
#'     col    <- if (metric == "counts") "Admissions" else "Rate"
#'     barplot(data[[col]])
#'   },
#'   data = hospital_data
#' )
#' }
#'
#' @seealso \code{\link{phs_switch}()}, \code{\link{phs_control_panel}()}
#'
#' @export
get_switch_value <- function(id, session = shiny::getDefaultReactiveDomain()) {
  if (is.null(session)) {
    warning("get_switch_value() called outside a reactive context", call. = FALSE)
    return(NULL)
  }
  page_id    <- session$userData[["phs_page_id"]] %||% "global"
  page_key   <- paste0(page_id, "_switch_", id)
  global_key <- paste0("global_switch_", id)

  rfn <- session$userData[[page_key]] %||% session$userData[[global_key]]
  if (is.function(rfn)) rfn() else NULL
}


#' Build Active Filter Description
#'
#' @description
#' Generates a human-readable description of all active filters for display
#' on the page. Covers both global-scope and page-scope filters.
#'
#' @param session Shiny session object.
#' @param page_id Character. The page ID.
#' @param filter_descriptors List of filter descriptor objects (page-level).
#'
#' @return A reactive that returns an HTML tag describing the active filters,
#'   or \code{NULL} if no filters are active.
#'
#' @keywords internal
build_filter_description_reactive <- function(session, page_id,
                                               filter_descriptors) {
  shiny::reactive({
    page_prefix <- paste0(page_id, "_filter_")

    # Build id->label from page AND global descriptors so that global filter
    # values show their human-readable label rather than the raw filter ID.
    global_descs <- session$userData$global_filter_descriptors %||% list()
    all_descs    <- c(global_descs, filter_descriptors)
    desc_map     <- if (length(all_descs) > 0) {
      stats::setNames(
        vapply(all_descs, `[[`, character(1), "label"),
        vapply(all_descs, `[[`, character(1), "id")
      )
    } else {
      character(0)
    }

    all_keys    <- names(session$userData)
    global_keys <- grep("^global_filter_", all_keys, value = TRUE)
    page_keys   <- grep(paste0("^", page_prefix), all_keys, value = TRUE)

    parts <- character(0)

    for (key in c(global_keys, page_keys)) {
      filter_reactive <- session$userData[[key]]
      if (!is.function(filter_reactive)) next

      spec <- tryCatch(filter_reactive(), error = function(e) NULL)
      if (is.null(spec)) next  # "All" / inactive

      filter_id <- spec$id
      label     <- desc_map[[filter_id]] %||% filter_id
      val       <- spec$value

      # Sort list values for deterministic display; range/date values keep order.
      sorted_val <- if (length(val) == 2 &&
                        (inherits(val, "Date") || is.numeric(val))) {
        val  # range - preserve min/max order
      } else {
        sort(as.character(val))
      }
      val_text <- if (length(sorted_val) > 3) {
        paste0(
          paste(sorted_val[1:3], collapse = ", "),
          sprintf(" (+%d more)", length(sorted_val) - 3)
        )
      } else if (length(sorted_val) > 1) {
        paste(sorted_val, collapse = ", ")
      } else {
        as.character(sorted_val)
      }

      parts <- c(parts, paste0(label, ": ", val_text))
    }

    if (length(parts) == 0) return(NULL)

    htmltools::tags$div(
      class = "phs-filter-description",
      role = "status",
      `aria-live` = "polite",
      htmltools::tags$span(
        class = "phs-filter-description-label",
        bsicons::bs_icon("funnel-fill"),
        " Filtered by: "
      ),
      htmltools::tags$span(
        class = "phs-filter-description-values",
        paste(parts, collapse = " | ")
      )
    )
  })
}


#' Build Filter Caption for Components
#'
#' @description
#' Generates a mandatory caption showing which filters are applied to a
#' specific data component (table, chart, or KPI). Displayed below the
#' component title to inform users how the data is being filtered.
#'
#' Covers both global and page-scoped active filters. If a filter targets a
#' column absent from this component's data, a "not applied" disclosure is
#' included (governance requirement - active filters must always be disclosed).
#'
#' @param session Shiny session object.
#' @param page_id Character. The page ID.
#' @param component_filters \code{"all"}, \code{NULL}, or character vector
#'   of specific filter IDs applied to this component.
#' @param filter_descriptors List of filter descriptor objects (page-level).
#' @param data_r Optional reactive or function returning the current data frame.
#'   When provided, column-missing "not applied" disclosures are generated.
#'   Default: \code{NULL} (no column-missing checks).
#'
#' @return A reactive that returns an HTML tag, or \code{NULL} if no
#'   caption is needed.
#'
#' @keywords internal
build_component_filter_caption <- function(session, page_id,
                                            component_filters,
                                            filter_descriptors,
                                            data_r = NULL) {
  shiny::reactive({
    if (is.null(component_filters)) return(NULL)

    # Collect all in-scope userData keys (global first, then page)
    all_keys    <- names(session$userData)
    global_keys <- grep("^global_filter_", all_keys, value = TRUE)
    page_prefix <- paste0(page_id, "_filter_")
    page_keys   <- grep(paste0("^", page_prefix), all_keys, value = TRUE)

    key_map <- stats::setNames(
      c(global_keys, page_keys),
      c(sub("^global_filter_", "", global_keys),
        sub(paste0("^", page_prefix), "", page_keys))
    )

    # Descriptor lookup:
    #   - Global descriptors: read from session$userData (set once by the global
    #     filter panel; the key is unique so there is no cross-page conflict).
    #   - Page descriptors: use the context-provided parameter directly.
    #     session$userData$page_filter_descriptors is intentionally NOT used here
    #     because session$userData is shared across all module sessions - every
    #     page's filter panel server overwrites that key at startup, so the value
    #     read at reactive evaluation time may belong to a different page.
    global_descs <- session$userData$global_filter_descriptors %||% list()
    all_descs    <- c(global_descs, filter_descriptors)
    desc_map     <- stats::setNames(
      all_descs,
      vapply(all_descs, `[[`, character(1), "id")
    )

    all_filter_ids <- names(key_map)
    if (!identical(component_filters, "all")) {
      all_filter_ids <- intersect(all_filter_ids, component_filters)
    }
    if (length(all_filter_ids) == 0) return(NULL)

    data_cols <- if (!is.null(data_r)) {
      tryCatch(names(data_r()), error = function(e) NULL)
    } else {
      NULL
    }

    active_parts  <- character(0)
    skipped_parts <- character(0)

    for (filter_id in all_filter_ids) {
      key             <- key_map[[filter_id]]
      filter_reactive <- session$userData[[key]]
      if (!is.function(filter_reactive)) next

      spec <- tryCatch(filter_reactive(), error = function(e) NULL)
      if (is.null(spec)) next

      desc  <- desc_map[[filter_id]]
      label <- if (!is.null(desc)) desc$label else filter_id

      if (!is.null(data_cols) &&
          !is.null(spec$column) &&
          spec$operator != "custom" &&
          !spec$column %in% data_cols) {
        skipped_parts <- c(skipped_parts,
          sprintf('%s not applied \u2014 column "%s" absent from this dataset',
                  label, spec$column))
        next
      }

      val <- spec$value
      # Exhaustive - no truncation; range/date values joined with en-dash;
      # list values sorted alphabetically for deterministic display order.
      val_text <- if (length(val) == 2 &&
                      (inherits(val, "Date") || (is.numeric(val) &&
                       !identical(spec$operator, "%in%")))) {
        paste(val, collapse = " \u2013 ")
      } else {
        paste(sort(as.character(val)), collapse = ", ")
      }
      active_parts <- c(active_parts, paste0(label, ": ", val_text))
    }

    if (length(active_parts) == 0 && length(skipped_parts) == 0) return(NULL)

    caption_parts <- list()

    if (length(active_parts) > 0) {
      caption_text <- paste(active_parts, collapse = " | ")
      caption_parts <- c(caption_parts, list(
        htmltools::tags$span(
          class = "phs-filter-caption-active",
          bsicons::bs_icon("funnel"),
          paste0(" Filters applied: ", caption_text)
        )
      ))
    }

    if (length(skipped_parts) > 0) {
      for (msg in skipped_parts) {
        caption_parts <- c(caption_parts, list(
          htmltools::tags$span(
            class = "phs-filter-caption-skipped",
            bsicons::bs_icon("exclamation-triangle"),
            paste0(" ", msg)
          )
        ))
      }
    }

    htmltools::tags$div(
      class        = "phs-component-filter-caption",
      `aria-label` = paste(c(active_parts, skipped_parts), collapse = "; "),
      `aria-live`  = "polite",
      caption_parts
    )
  })
}


# ---------------------------------------------------------------------------
# Composition-time walker: does a page contain any data component whose
# `filters` argument would consume filter state? Used by materialise.phs_page
# to decide whether to warn when the user has suppressed the control panel
# (controls = FALSE) while global filters are declared at the app level.
#
# "Filtered" means the component's `filters` slot is the default `"all"` or a
# non-empty character vector. `filters = NULL` means the component opts out.
# Only leaf data components (phs_kpi / phs_table / phs_chart) carry filters;
# containers are walked recursively.
page_has_filtered_components <- function(node) {
  if (inherits(node, c("phs_kpi", "phs_table", "phs_chart"))) {
    f <- node$filters
    return(!is.null(f) && (identical(f, "all") || length(f) > 0))
  }
  children <- node$children %||% list()
  for (child in children) {
    if (page_has_filtered_components(child)) return(TRUE)
  }
  FALSE
}
