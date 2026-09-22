# Export seam
#
# Every chart and table download in phsshiny goes through this file. The
# browser dialog sends the reader's choices, the server checks them here,
# writes the file, and the browser fetches it through the component's hidden
# download link. Plotly images are the one exception. Plotly has already drawn
# the chart in the browser, so those images are written there and never reach
# the server.


# The formats each kind of export offers. SVG for static charts is removed at
# check time when the server has no Cairo graphics support.
.EXPORT_FORMATS <- list(image = c("png", "svg"), data = c("csv", "xlsx"))

.EXPORT_SIZE_MIN <- 300L
.EXPORT_SIZE_MAX <- 4000L


#' Refuse a download request with a message a reader can act on
#' @keywords internal
#' @noRd
export_refusal <- function(message) {
  rlang::abort(message, class = "phs_export_refused")
}


#' Whether the server can draw SVG files
#'
#' @description
#' R's own SVG device needs Cairo. Where it is missing the dialog does not
#' offer SVG for static charts, rather than failing after the reader chose it.
#'
#' @return Logical.
#' @keywords internal
export_svg_available <- function() {
  isTRUE(capabilities("cairo"))
}


#' File extension for an export format
#' @param format Character. One of the formats in \code{.EXPORT_FORMATS}.
#' @return Character.
#' @keywords internal
export_extension <- function(format) {
  format
}


#' Check download settings sent by the browser
#'
#' @description
#' The browser is not trusted to send only what the dialog offered. Each
#' field is checked against what the component allows, and anything else is
#' refused with a message the dialog shows to the reader.
#'
#' @param settings List parsed from the browser message.
#' @param target List describing the component:
#'   \code{kind} (\code{"chart"} or \code{"table"}), \code{engine},
#'   \code{allow_all_rows} and \code{svg_available}.
#'
#' @return A list with \code{what}, \code{format}, \code{width},
#'   \code{height}, \code{annotate}, \code{rows} and \code{filename}. The file
#'   name includes its extension.
#' @keywords internal
check_export_settings <- function(settings, target) {
  if (!is.list(settings)) {
    export_refusal("The download settings could not be read.")
  }

  allowed_what <- if (identical(target$kind, "chart")) c("image", "data") else "data"
  what <- settings$what %||% "data"
  if (!is.character(what) || length(what) != 1L || !what %in% allowed_what) {
    export_refusal("This download type is not available here.")
  }

  formats <- .EXPORT_FORMATS[[what]]
  if (identical(what, "image") && !isTRUE(target$svg_available) &&
    !identical(target$engine, "plotly")) {
    formats <- setdiff(formats, "svg")
  }
  format <- settings$format
  if (!is.character(format) || length(format) != 1L || !format %in% formats) {
    export_refusal("This file format is not available here.")
  }

  width <- NULL
  height <- NULL
  annotate <- TRUE
  if (identical(what, "image")) {
    width <- check_export_size(settings$width)
    height <- check_export_size(settings$height)
    annotate <- settings$annotate %||% TRUE
    if (!is.logical(annotate) || length(annotate) != 1L || is.na(annotate)) {
      export_refusal("The title and source setting could not be read.")
    }
  }

  rows <- "shown"
  if (identical(what, "data")) {
    rows <- settings$rows %||% "shown"
    allowed_rows <- if (isTRUE(target$allow_all_rows)) c("shown", "all") else "shown"
    if (!is.character(rows) || length(rows) != 1L || !rows %in% allowed_rows) {
      export_refusal("All rows are not available for this download.")
    }
  }

  stem <- settings$filename
  if (!is.character(stem) || length(stem) != 1L || !nzchar(trimws(stem))) {
    stem <- "download"
  }
  stem <- substr(export_file_stem(trimws(stem)), 1L, 100L)

  list(
    what     = what,
    format   = format,
    width    = width,
    height   = height,
    annotate = annotate,
    rows     = rows,
    filename = paste0(stem, ".", export_extension(format))
  )
}


# A whole number of pixels within the allowed range, or a refusal.
check_export_size <- function(value) {
  ok <- is.numeric(value) && length(value) == 1L && !is.na(value) &&
    value == round(value) &&
    value >= .EXPORT_SIZE_MIN && value <= .EXPORT_SIZE_MAX
  if (!ok) {
    export_refusal(sprintf(
      "Width and height must be whole numbers from %d to %d pixels.",
      .EXPORT_SIZE_MIN, .EXPORT_SIZE_MAX
    ))
  }
  as.integer(value)
}


#' Filter lines for an export
#'
#' @description
#' Reads the same outcome record the "Filtered by" caption reads, so a file
#' and the card it came from describe the filtering the same way.
#'
#' @param outcomes List of outcomes from \code{\link{apply_filter_set}()}.
#' @param desc_map Named list from \code{\link{build_filter_descriptor_map}()}.
#'
#' @return Character vector, one line per filter.
#' @keywords internal
export_filter_lines <- function(outcomes, desc_map) {
  lines <- vapply(outcomes, function(o) {
    parts <- filter_outcome_parts(o, desc_map)
    if (identical(o$outcome, "applied")) {
      paste0(parts$label, ": ", parts$value_text %||% "")
    } else {
      filter_not_applied_text(o, parts$label)
    }
  }, character(1))
  unname(lines)
}


#' Describe an export
#'
#' @param title,subtitle Character or \code{NULL}. The component's title and
#'   subtitle.
#' @param metadata Named list or \code{NULL}. The component's metadata. Reads
#'   \code{source}, \code{data_period} and \code{notes}.
#' @param filter_lines Character vector from \code{export_filter_lines()}.
#' @param rows \code{"shown"} or \code{"all"}.
#' @param exported Date the file was made.
#'
#' @return A named list.
#' @keywords internal
export_about <- function(title, subtitle, metadata, filter_lines,
                         rows = "shown", exported = Sys.Date()) {
  list(
    title       = title,
    subtitle    = subtitle,
    source      = metadata$source,
    data_period = metadata$data_period,
    notes       = metadata$notes,
    filters     = filter_lines,
    rows        = if (identical(rows, "all")) "All rows" else "Rows as shown",
    exported    = trimws(format(exported, "%e %B %Y")),
    licence     = paste(
      "Contains public sector information licensed under the Open",
      "Government Licence v3.0:",
      phs_config_get("footer.ogl_license_url")
    )
  )
}


#' The "About this data" sheet
#' @param about List from \code{export_about()}.
#' @return A two-column data frame.
#' @keywords internal
export_about_frame <- function(about) {
  item <- function(label, value) {
    if (is.null(value) || length(value) == 0L) {
      return(NULL)
    }
    data.frame(Item = label, Detail = as.character(value))
  }
  filters <- if (length(about$filters) > 0L) about$filters else "None"
  frame <- rbind(
    item("Title", about$title),
    item("Subtitle", about$subtitle),
    item("Source", about$source),
    item("Data period", about$data_period),
    item("Notes", about$notes),
    item("Filter", filters),
    item("Rows", about$rows),
    item("Exported", about$exported),
    item("Licence", about$licence)
  )
  rownames(frame) <- NULL
  frame
}


#' One line of attribution for an exported image
#' @param about List from \code{export_about()}.
#' @return A single string.
#' @keywords internal
export_footer_text <- function(about) {
  parts <- c(
    if (!is.null(about$source)) paste0("Source: ", about$source, "."),
    if (length(about$filters) > 0L) {
      paste0("Filtered by ", paste(about$filters, collapse = ", "), ".")
    },
    paste0("Exported ", about$exported, ".")
  )
  paste(parts, collapse = " ")
}
