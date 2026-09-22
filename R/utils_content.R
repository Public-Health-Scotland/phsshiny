#' Content Helper Utilities
#'
#' @description
#' Internal helper functions used by the materialisation system for
#' content processing, trend detection, and server function composition.
#'
#' @name content-helpers
#' @keywords internal
NULL


#' Classify a numeric change into a trend direction
#'
#' @description
#' Maps the sign of a delta (value minus baseline) to a direction. \code{tol}
#' lets near-zero changes read as flat.
#'
#' @param delta Numeric scalar, or \code{NULL}.
#' @param tol Numeric. Absolute changes within \code{tol} are \code{"neutral"}.
#'
#' @return Character: \code{"up"}, \code{"down"}, or \code{"neutral"}.
#'
#' @keywords internal
direction_from_delta <- function(delta, tol = 0) {
  if (is.null(delta) || length(delta) != 1L || is.na(delta)) {
    return("neutral")
  }
  if (delta > tol) "up" else if (delta < -tol) "down" else "neutral"
}


#' Resolve a KPI pill's sentiment from direction and trend_val
#'
#' @description
#' Sentiment (\code{"good"} / \code{"bad"} / \code{"neutral"}) is a function of
#' the observed \code{direction} and the stable \code{trend_val} rule
#' (the meaning of an \emph{increase}). Colour is therefore recomputed each
#' render and never encodes a fixed outcome that could go stale on a refresh.
#'
#' @param direction Character. \code{"up"}, \code{"down"}, or \code{"neutral"}.
#' @param trend_val Character. \code{"positive"} (an increase is good),
#'   \code{"negative"} (an increase is bad), or \code{"neutral"} (no meaning).
#'
#' @return Character: \code{"good"}, \code{"bad"}, or \code{"neutral"}.
#'
#' @keywords internal
resolve_pill_sentiment <- function(direction, trend_val) {
  if (identical(trend_val, "neutral") || identical(direction, "neutral")) {
    return("neutral")
  }
  good_on_up <- identical(trend_val, "positive")
  is_good <- (direction == "up" && good_on_up) ||
    (direction == "down" && !good_on_up)
  if (is_good) "good" else "bad"
}


#' Build the text shown inside a KPI trend pill
#'
#' @description
#' Formats the magnitude of a change plus an optional comparison note. The
#' arrow icon (not a sign) carries direction, so the magnitude is always
#' rendered positive.
#'
#' @param delta Numeric scalar. The signed change.
#' @param format Character. The KPI value format (see \code{phs_kpi()}).
#' @param label Character or \code{NULL}. Comparison note, e.g. "vs target".
#' @param signed Logical. When \code{TRUE}, prefix the magnitude with its sign
#'   (used for neutral pills, which show no arrow so the sign carries
#'   direction). When \code{FALSE}, the accompanying arrow carries direction.
#'
#' @return Character. e.g. \code{"3.8 pts vs target"} or \code{"+400 vs plan"}.
#'
#' @keywords internal
build_pill_text <- function(delta, format = "number", label = NULL,
                            signed = FALSE) {
  mag <- abs(delta)
  if (identical(format, "percent")) {
    body <- paste0(format(round(mag * 100, 1), nsmall = 1, trim = TRUE), " pts")
  } else {
    body <- format_kpi_value(mag, format)
  }
  if (signed && !is.na(delta) && delta != 0) {
    body <- paste0(if (delta > 0) "+" else "-", body)
  }
  if (is.null(label) || !nzchar(label)) body else paste0(body, " ", label)
}


#' Resolve a KPI trend (direction, sentiment, pill text)
#'
#' @description
#' One mechanism for both trend modes. When \code{trend} is a string it is
#' shown verbatim, with the arrow taken from an explicit leading sign. When
#' \code{trend} is a number it is a baseline, and the change from \code{value}
#' is computed. Returns \code{NULL} when there is nothing to show (no trend, or
#' a non-finite value), which the renderer treats as "draw no pill".
#'
#' @param value_num Numeric scalar or \code{NULL}. The KPI's hero value.
#' @param trend Number, character string, or \code{NULL}. See \code{phs_kpi()}.
#' @param trend_label Character or \code{NULL}. Comparison note for a numeric
#'   trend.
#' @param trend_val,format See \code{phs_kpi()}.
#'
#' @return \code{list(direction, sentiment, text)} or \code{NULL}.
#'
#' @keywords internal
build_kpi_trend <- function(value_num, trend, trend_label = NULL,
                            trend_val = "neutral", format = "number") {
  if (is.null(trend)) {
    return(NULL)
  }

  # Literal string trend, shown as written. Direction comes from an explicit
  # leading plus or minus so the arrow stays predictable.
  if (is.character(trend)) {
    direction <- if (grepl("^\\s*\\+", trend)) {
      "up"
    } else if (grepl("^\\s*-", trend)) {
      "down"
    } else {
      "neutral"
    }
    return(list(
      direction = direction,
      sentiment = resolve_pill_sentiment(direction, trend_val),
      text = trend
    ))
  }

  # Numeric baseline. The change is value minus baseline.
  if (is.null(value_num) || length(value_num) != 1L || is.na(value_num) ||
    is.na(trend)) {
    return(NULL)
  }
  delta <- value_num - trend
  direction <- direction_from_delta(delta)
  sentiment <- resolve_pill_sentiment(direction, trend_val)
  # A neutral pill shows no arrow, so the sign carries direction. A good or bad
  # pill has an arrow and shows the unsigned magnitude.
  list(
    direction = direction,
    sentiment = sentiment,
    text = build_pill_text(delta, format, trend_label,
      signed = sentiment == "neutral"
    )
  )
}


#' Aggregate a single column with a named aggregation
#'
#' @param df Data frame or \code{NULL}.
#' @param column Character. Column name.
#' @param calc Character. One of sum/mean/median/count/max/min.
#' @return Numeric scalar, or \code{NA_real_} on any failure.
#' @keywords internal
aggregate_column <- function(df, column, calc) {
  if (is.null(df) || is.null(column) || is.null(calc) ||
    !column %in% names(df)) {
    return(NA_real_)
  }
  col <- df[[column]]
  res <- tryCatch(
    switch(calc,
      sum    = sum(col, na.rm = TRUE),
      mean   = mean(col, na.rm = TRUE),
      median = stats::median(col, na.rm = TRUE),
      count  = length(col),
      max    = max(col, na.rm = TRUE),
      min    = min(col, na.rm = TRUE),
      NA_real_
    ),
    error = function(e) NA_real_,
    warning = function(w) NA_real_ # e.g. max/min over zero rows -> -Inf/Inf
  )
  # Coerce non-finite results (NaN from mean of empty, +/-Inf from max/min of
  # empty) to NA so the KPI shows an em-dash and no spurious pill.
  if (length(res) == 1L && is.numeric(res) && !is.finite(res)) NA_real_ else res
}


#' Compose multiple server functions into one
#'
#' @description
#' Takes a list of materialise results (each with a \code{$server}
#' element) and composes all non-NULL server functions into a single
#' server function.
#'
#' @param results List. Each element should have a \code{$server} element
#'   (function or NULL).
#'
#' @return A single server function with signature
#'   \code{function(input, output, session)}, or \code{NULL} if no server
#'   functions exist.
#'
#' @keywords internal
compose_servers <- function(results) {
  servers <- Filter(
    Negate(is.null),
    lapply(results, function(r) r$server)
  )

  if (length(servers) == 0) {
    return(NULL)
  }

  function(input, output, session) {
    for (srv in servers) {
      srv(input, output, session)
    }
  }
}


#' Build metadata footer for charts and tables
#'
#' @description
#' Creates a formatted footer displaying metadata such as source,
#' data period, notes, etc. Items are separated by middle dots.
#'
#' @param metadata Named list or NULL. Metadata to display
#' @return HTML div or NULL
#' @keywords internal
build_metadata_footer <- function(metadata = NULL) {
  if (is.null(metadata) || length(metadata) == 0) {
    return(NULL)
  }

  # Format metadata items
  items <- lapply(names(metadata), function(key) {
    value <- metadata[[key]]
    if (is.null(value) || value == "") {
      return(NULL)
    }

    # For known keys, use specific labels
    label <- switch(key,
      source = "Source",
      data_period = "Data period",
      update_frequency = "Updated",
      notes = "Notes",
      model = "Model",
      coverage = "Coverage",
      {
        # Default: capitalize first letter, replace underscores
        formatted_key <- gsub("_", " ", key)
        paste0(
          toupper(substring(formatted_key, 1, 1)),
          substring(formatted_key, 2)
        )
      }
    )

    paste0(label, ": ", value)
  })

  # Remove NULL items
  items <- Filter(Negate(is.null), items)

  if (length(items) == 0) {
    return(NULL)
  }

  # Join items with middle dot separator
  footer_text <- paste(items, collapse = " \u00B7 ")

  htmltools::tags$div(
    class = "phs-content-metadata",
    htmltools::tags$small(footer_text)
  )
}


#' Build download button for charts or tables
#'
#' @param download_id Character. The Shiny output ID for download handler
#' @param label Character. Button label
#' @param icon_name Character. Bootstrap icon name
#' @return HTML button
#' @keywords internal
build_download_button <- function(download_id, label = "Download",
                                  icon_name = "download") {
  # Create button with custom HTML structure to use bsicons
  htmltools::tags$a(
    id = download_id,
    class = "btn btn-sm btn-outline-secondary phs-download-btn shiny-download-link",
    href = "",
    target = "_blank",
    download = NA,
    bsicons::bs_icon(icon_name),
    # Spacing between the icon and label is provided by the parent's
    # `display: inline-flex; gap: ...` in `_tables.scss` - no inline margin.
    htmltools::tags$span(label)
  )
}


#' htmlDependency for Tab-Download Toggle JS
#'
#' @description
#' Provides the JavaScript that toggles download buttons when switching
#' between Chart/Data tabs. Uses event delegation on
#' \code{[data-phs-tab-download]} containers, so the script is loaded once
#' regardless of how many tabbed charts exist in the app.
#'
#' @return An \code{htmltools::htmlDependency} for the tab-download script.
#' @keywords internal
phs_tab_download_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-tab-download",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-tab-download.js",
    all_files = FALSE
  )
}


#' htmlDependency for Chart Controls Disclosure JS
#'
#' @description
#' Provides the toggle handler for the chart card's collapsible Controls
#' disclosure. Implements the W3C ARIA "disclosure" pattern: a
#' \code{<button aria-expanded aria-controls>} trigger paired with a
#' sibling \code{<div role="region" hidden>} panel. Uses event
#' delegation on \code{document} so the script is loaded once for the
#' whole app even when many charts have collapsible controls.
#'
#' @return An \code{htmltools::htmlDependency} for the chart-controls script.
#' @keywords internal
phs_chart_controls_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-chart-controls",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-chart-controls.js",
    all_files = FALSE
  )
}


#' Build DT options for PHS data tables
#'
#' @description
#' Constructs a consistent set of DT/DataTables options used by both
#' \code{materialise.phs_table} and the data tab in \code{materialise.phs_chart}.
#' Centralises language strings, DOM structure logic, and pagination decisions.
#'
#' @param data A data frame. Used to determine if pagination is needed.
#' @param page_length Integer. Number of rows per page (default 10).
#' @param searchable Logical. Whether to include a search/filter box (default FALSE).
#'
#' @return A named list of DT options suitable for \code{DT::datatable(options = ...)}.
#'
#' @keywords internal
build_dt_options <- function(data, page_length = 10L, searchable = FALSE) {
  needs_paging <- nrow(data) > page_length

  dt_options <- list(
    pageLength = page_length,
    paging = needs_paging,
    lengthChange = FALSE,
    searching = searchable,
    info = needs_paging,
    ordering = TRUE,
    autoWidth = TRUE,
    language = list(
      search = "Filter:",
      paginate = list(
        previous = "Previous",
        `next` = "Next"
      ),
      info = "Showing _START_ to _END_ of _TOTAL_ rows",
      infoEmpty = "No rows to show",
      infoFiltered = "(filtered from _MAX_ total rows)"
    )
  )

  # Set DOM structure based on features
  dt_options$dom <- if (searchable && needs_paging) {
    "ftip"
  } else if (searchable) {
    "ft"
  } else if (needs_paging) {
    "tip"
  } else {
    "t"
  }

  dt_options
}


#' Format KPI Value
#'
#' @description
#' Formats a numeric value for display in a KPI card.
#'
#' @param value Numeric. Value to format.
#' @param format Character. Format type: \code{"number"}, \code{"percent"},
#'   \code{"currency"}, or \code{"none"}. Default: \code{"number"}.
#'
#' @return Character. Formatted value.
#'
#' @keywords internal
format_kpi_value <- function(value, format = "number") {
  # Guard NULL and non-scalar before is.na(), which returns logical(0) for
  # NULL and a vector for a length > 1 value, either of which breaks the if.
  # aggregate_column() can return a zero-length value, so this is reachable.
  if (is.null(value) || length(value) != 1L || is.na(value)) {
    return("\u2014") # Em dash for missing values
  }

  switch(format,
    "number" = format(
      round(value, 0),
      big.mark = ",",
      scientific = FALSE,
      trim = TRUE
    ),
    "percent" = paste0(
      format(round(value * 100, 1), nsmall = 1, trim = TRUE),
      "%"
    ),
    "currency" = paste0(
      "\u00A3", # Pound sign
      format(
        round(value, 2),
        big.mark = ",",
        nsmall = 2,
        scientific = FALSE,
        trim = TRUE
      )
    ),
    "none" = as.character(value),
    as.character(value)
  )
}


#' Load a compliance / about markdown template
#'
#' @description
#' Reads a markdown template, applies \code{{{placeholder}}} substitutions,
#' and splits it into a page title (the first \code{# Heading} line) and
#' the remaining body. The template's H1 is the editorial source of truth
#' for what the page is called - it lives in the markdown so a maintainer
#' can edit page wording in one place. The first \code{# Heading} line is
#' consumed as the title and stripped from the body to avoid a duplicate H1.
#'
#' @param path Character. Absolute path to a markdown template (typically
#'   from \code{system.file("templates", "x.md", package = "phsshiny")}).
#' @param substitutions Named list of \code{{{placeholder}}} replacements.
#' @param fallback_title Character. Used when the template is missing.
#' @param fallback_body Character. Used when the template is missing.
#'
#' @return A list with \code{title} (character) and \code{body} (character).
#'
#' @keywords internal
load_compliance_template <- function(path,
                                     substitutions = list(),
                                     fallback_title,
                                     fallback_body) {
  if (is.null(path) || path == "" || !file.exists(path)) {
    return(list(title = fallback_title, body = fallback_body))
  }

  raw <- paste(
    readLines(path, warn = FALSE, encoding = "UTF-8"),
    collapse = "\n"
  )
  Encoding(raw) <- "UTF-8"

  for (key in names(substitutions)) {
    raw <- gsub(
      paste0("{{", key, "}}"),
      substitutions[[key]] %||% "",
      raw,
      fixed = TRUE, useBytes = TRUE
    )
  }
  Encoding(raw) <- "UTF-8"

  # Extract first `# Heading` line; strip it from the body.
  lines <- strsplit(raw, "\n", fixed = TRUE)[[1]]
  h1_idx <- which(grepl("^#\\s+\\S", lines) & !grepl("^##", lines))[1]

  if (is.na(h1_idx)) {
    # No top-level H1 found - keep the whole body, fall back to the
    # supplied title. This is permissive: editors who change the
    # template structure won't get a hard error, just lose the
    # source-of-truth title.
    return(list(title = fallback_title, body = raw))
  }

  title <- sub("^#\\s+", "", lines[[h1_idx]])
  # Drop the H1 line and any immediately-following blank lines so the
  # body doesn't start with leading whitespace.
  body_lines <- lines[-h1_idx]
  while (length(body_lines) > 0 && !nzchar(trimws(body_lines[[1]]))) {
    body_lines <- body_lines[-1]
  }
  body <- paste(body_lines, collapse = "\n")

  list(title = title, body = body)
}
