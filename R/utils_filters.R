#' Filter Application Utilities
#'
#' @description
#' Internal helper functions for applying page filters to data.
#' Used by tables, charts, and KPIs to automatically respect active filters.
#'
#' @name filter-utils
#' @keywords internal
NULL


#' Apply Page Filters to Data
#'
#' @description
#' Applies all active page filters to a dataframe. Used internally by
#' \code{phs_table()}, \code{phs_chart()}, and \code{phs_kpi()} to
#' automatically filter data based on filter state.
#'
#' Filters are scoped per-page to prevent leakage between pages.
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

  # Get all filter keys from session userData, scoped to this page
  # This prevents filter leakage between pages
  page_prefix <- if (!is.null(page_id)) {
    paste0(page_id, "_filter_")
  } else {
    "filter_"  # Fallback for backward compatibility
  }

  filter_keys <- names(session$userData)
  filter_keys <- filter_keys[startsWith(filter_keys, page_prefix)]

  if (length(filter_keys) == 0) {
    return(df)  # No filters active for this page
  }

  # Filter to requested filters only
  if (!is.null(filters)) {
    requested_keys <- paste0(page_prefix, filters)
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
      next  # Filter disabled (e.g., "All" selected) or errored
    }

    # Apply this filter
    df <- tryCatch(
      apply_single_filter(df, filter_spec),
      error = function(e) {
        # Log error but don't crash the app
        warning(
          sprintf(
            "Filter '%s' failed on column '%s': %s",
            filter_spec$id,
            filter_spec$column %||% "(unknown)",
            e$message
          ),
          call. = FALSE
        )
        df  # Return unfiltered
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
#' Useful for custom server logic that needs to access filter state.
#'
#' @param session Shiny session object.
#' @param page_id Character or \code{NULL}. The page ID to scope filter reads.
#'   If \code{NULL}, searches all filter keys. Default: \code{NULL}.
#'
#' @return Named list of filter values (filter ID -> value).
#'
#' @examples
#' \dontrun{
#' # In server function
#' server <- function(input, output, session) {
#'   active_filters <- get_active_filters(session)
#'   # active_filters = list(board = "NHS Lothian", year_range = c(2021, 2023))
#' }
#' }
#'
#' @export
get_active_filters <- function(session, page_id = NULL) {
  filter_keys <- names(session$userData)

  # Scope to page if page_id provided, otherwise search all filter keys
  prefix <- if (!is.null(page_id)) {
    paste0(page_id, "_filter_")
  } else {
    "_filter_"
  }

  filter_keys <- filter_keys[grepl(prefix, filter_keys, fixed = TRUE)]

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




#' Create a Filtered Data Reactive
#'
#' @description
#' Factory function that creates a Shiny reactive for filtered data.
#' Used by \code{materialise.phs_table()}, \code{materialise.phs_chart()},
#' and \code{materialise.phs_kpi()} to avoid code duplication.
#'
#' @param data Data frame or function returning a data frame.
#' @param filters \code{"all"} (apply all page filters), \code{NULL}
#'   (disable filtering), or character vector of specific filter IDs.
#' @param context Materialisation context containing \code{page_id}.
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

      # Apply page filters unless disabled
      if (!is.null(filters)) {
        filter_ids <- if (identical(filters, "all")) NULL else filters
        page_id <- context$page_id
        df <- apply_page_filters(df, session, filters = filter_ids,
                                 page_id = page_id)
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
#' # Inside phs_custom() — wire up a plotly chart to page filters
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


#' Build Active Filter Description
#'
#' @description
#' Generates a human-readable description of active filters for display
#' on the page. Shows which filters are applied and their current values.
#'
#' @param session Shiny session object.
#' @param page_id Character. The page ID.
#' @param filter_descriptors List of filter descriptor objects.
#'
#' @return A reactive that returns an HTML tag describing the active filters,
#'   or \code{NULL} if no filters are active.
#'
#' @keywords internal
build_filter_description_reactive <- function(session, page_id,
                                               filter_descriptors) {
  shiny::reactive({
    if (length(filter_descriptors) == 0) return(NULL)

    page_prefix <- paste0(page_id, "_filter_")
    parts <- character(0)

    for (filter in filter_descriptors) {
      key <- paste0(page_prefix, filter$id)
      filter_reactive <- session$userData[[key]]

      if (!is.function(filter_reactive)) next

      spec <- tryCatch(filter_reactive(), error = function(e) NULL)

      if (is.null(spec)) {
        # Filter is in "All" / disabled state
        next
      }

      val <- spec$value
      label <- filter$label

      # Format the value for display
      val_text <- if (length(val) > 3) {
        paste0(
          paste(val[1:3], collapse = ", "),
          sprintf(" (+%d more)", length(val) - 3)
        )
      } else if (length(val) > 1) {
        paste(val, collapse = ", ")
      } else {
        as.character(val)
      }

      parts <- c(parts, paste0(label, ": ", val_text))
    }

    if (length(parts) == 0) {
      return(NULL)
    }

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
#' Generates a caption showing which filters are applied to a specific
#' data component (table, chart, or KPI). Displayed below the component
#' title to inform users how the data is being filtered.
#'
#' @param session Shiny session object.
#' @param page_id Character. The page ID.
#' @param component_filters \code{"all"}, \code{NULL}, or character vector
#'   of specific filter IDs applied to this component.
#' @param filter_descriptors List of filter descriptor objects.
#'
#' @return A reactive that returns an HTML tag, or \code{NULL} if no
#'   caption is needed.
#'
#' @keywords internal
build_component_filter_caption <- function(session, page_id,
                                            component_filters,
                                            filter_descriptors) {
  shiny::reactive({
    if (is.null(component_filters) || length(filter_descriptors) == 0) {
      return(NULL)
    }

    page_prefix <- paste0(page_id, "_filter_")
    active_parts <- character(0)

    for (filter in filter_descriptors) {
      # If component specifies specific filters, check if this one is included
      if (!identical(component_filters, "all")) {
        if (!filter$id %in% component_filters) next
      }

      key <- paste0(page_prefix, filter$id)
      filter_reactive <- session$userData[[key]]

      if (!is.function(filter_reactive)) next

      spec <- tryCatch(filter_reactive(), error = function(e) NULL)

      if (!is.null(spec)) {
        val <- spec$value
        # Format the value for inline display next to its label
        val_text <- if (length(val) == 2 &&
                          (inherits(val, "Date") || is.numeric(val) ||
                           !identical(spec$operator, "%in%"))) {
          # Range values (date or numeric): use en-dash
          paste(val, collapse = "\u2013")
        } else if (length(val) > 3) {
          paste0(paste(val[1:3], collapse = ", "),
                 sprintf(" (+%d more)", length(val) - 3))
        } else if (length(val) > 1) {
          paste(val, collapse = ", ")
        } else {
          as.character(val)
        }
        active_parts <- c(active_parts, paste0(filter$label, ": ", val_text))
      }
    }

    if (length(active_parts) == 0) return(NULL)

    caption_text <- paste(active_parts, collapse = " | ")

    htmltools::tags$div(
      class = "phs-component-filter-caption",
      `aria-label` = paste("Data filtered by:", caption_text),
      bsicons::bs_icon("funnel"),
      paste0(" ", caption_text)
    )
  })
}
