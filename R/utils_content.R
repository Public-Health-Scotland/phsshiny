#' Content Helper Utilities
#'
#' @description
#' Internal helper functions used by the materialisation system for
#' content processing, trend detection, and server function composition.
#'
#' @name content-helpers
#' @keywords internal
NULL


#' Detect trend direction from a trend string
#'
#' @description
#' Analyses a trend string (e.g., \code{"+2.1\%"}, \code{"-0.5"}) and
#' returns the direction. Strings starting with \code{+} or a digit are
#' \code{"up"}, strings starting with \code{-} are \code{"down"}, and
#' anything else is \code{"neutral"}.
#'
#' @param trend Character or \code{NULL}. The trend string to analyse.
#'
#' @return Character: \code{"up"}, \code{"down"}, or \code{"neutral"}.
#'
#' @keywords internal
detect_trend_direction <- function(trend) {
  # Defensive against zero-length and non-character input
  if (is.null(trend) || !is.character(trend) || length(trend) != 1L ||
        is.na(trend) || !nzchar(trend)) {
    return("neutral")
  }

  trend_clean <- trimws(trend)

  if (grepl("^\\+", trend_clean)) {
    return("up")
  }
  if (grepl("^[0-9]", trend_clean) && !grepl("^0[%]?$", trend_clean)) {
    return("up")
  }
  if (grepl("^-", trend_clean)) {
    return("down")
  }

  "neutral"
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
  if (is.na(value) || is.null(value)) {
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
