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
#' Checked while building every chart and table card, and again on every
#' download request, so the underlying probe is run once per process and
#' cached rather than opening a device on every call. The result cannot
#' change while the process is running.
#'
#' @return Logical.
#' @keywords internal
export_svg_available <- local({
  cached <- NULL
  function() {
    if (is.null(cached)) {
      cached <<- probe_svg_device()
    }
    cached
  }
})


# R's own SVG device needs Cairo. capabilities("cairo") can say yes while
# the device still fails to open, on a machine that declares Cairo support
# but is missing the graphics libraries underneath it, so this opens and
# closes a throwaway device to confirm it actually works. Kept as its own
# uncached function so a test can exercise both outcomes directly, without
# needing to reset export_svg_available()'s process-wide cache.
probe_svg_device <- function() {
  if (!isTRUE(capabilities("cairo"))) {
    return(FALSE)
  }
  file <- tempfile(fileext = ".svg")
  on.exit(unlink(file), add = TRUE)
  # A missing graphics library underneath a "yes" from capabilities("cairo")
  # surfaces as a warning on the way to the error, not just the error itself.
  suppressWarnings(tryCatch(
    {
      grDevices::svg(file)
      grDevices::dev.off()
      TRUE
    },
    error = function(e) FALSE
  ))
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
    filename = paste0(stem, ".", format)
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


#' Draw a static chart into an image file
#'
#' @description
#' Redraws the chart at the size the reader chose. When \code{about} is
#' given, the title and subtitle go above the plot and one line of
#' attribution goes below it. A ggplot carries these through \code{labs()},
#' which keeps its own layout. Base R graphics carries them through the
#' outer margins instead.
#'
#' @param file Character. Path to write.
#' @param render_func Function drawing the chart from \code{data}.
#' @param data Data frame to draw.
#' @param format \code{"png"} or \code{"svg"}.
#' @param width,height Integer pixels.
#' @param about List from \code{export_about()}, or \code{NULL} for the plot
#'   alone.
#'
#' @return Invisibly \code{NULL}.
#' @keywords internal
write_chart_image <- function(file, render_func, data, format, width, height,
                              about = NULL) {
  open_export_device(file, format, width, height)
  on.exit(grDevices::dev.off(), add = TRUE)

  if (is.data.frame(data) && nrow(data) == 0L) {
    graphics::plot.new()
    graphics::text(0.5, 0.5, "No data matches the current filters.", cex = 1.2)
    return(invisible(NULL))
  }

  footer_lines <- if (!is.null(about)) {
    strwrap(export_footer_text(about), width = max(40L, as.integer(width / 8)))
  }

  # Outer margins must be set before base graphics draw. A ggplot draws
  # through grid instead, so it ignores them and carries its own attribution
  # through annotate_ggplot() below.
  header_lines <- 1L + as.integer(!is.null(about$subtitle))
  if (!is.null(about)) {
    graphics::par(oma = c(length(footer_lines) + 1, 0, header_lines + 1, 0))
  }

  result <- tryCatch(render_func(data), error = function(e) e)
  if (inherits(result, "error")) {
    rlang::abort(conditionMessage(result), class = "phs_export_draw_failed")
  }

  if (inherits(result, "ggplot")) {
    # ggplot needs an explicit print to commit to the device. Base R draws
    # as a side effect of the render call.
    print(if (!is.null(about)) annotate_ggplot(result, about, footer_lines) else result)
  } else if (inherits(result, c("grob", "gTree"))) {
    grid::grid.draw(result)
  } else if (!is.null(about)) {
    graphics::mtext(about$title %||% "", side = 3, outer = TRUE,
      line = header_lines - 0.5, adj = 0, font = 2, cex = 1.1
    )
    if (!is.null(about$subtitle)) {
      graphics::mtext(about$subtitle, side = 3, outer = TRUE, line = 0.2, adj = 0)
    }
    graphics::mtext(paste(footer_lines, collapse = "\n"),
      side = 1, outer = TRUE, line = length(footer_lines) - 0.5,
      adj = 0, cex = 0.8
    )
  }
  invisible(NULL)
}


# Adds a ggplot's title, subtitle and attribution caption through labs(),
# kept separate from write_chart_image() so a test can check the labels a
# plot carries without printing it to a device.
annotate_ggplot <- function(plot, about, footer_lines) {
  plot + ggplot2::labs(
    title    = about$title,
    subtitle = about$subtitle,
    caption  = paste(footer_lines, collapse = "\n")
  )
}


# PNG at the exact pixel size, SVG at the same size in inches at 96 per
# inch, the resolution browsers assume.
open_export_device <- function(file, format, width, height) {
  switch(format,
    png = grDevices::png(file, width = width, height = height, res = 96, bg = "white"),
    svg = grDevices::svg(file, width = width / 96, height = height / 96, bg = "white"),
    stop(sprintf("Unknown image format: \"%s\".", format), call. = FALSE)
  )
}


#' Write data to a CSV or Excel file
#'
#' @description
#' CSV holds the data alone, so any tool reads it without surprises. Excel
#' adds an "About this data" sheet from \code{export_about_frame()}.
#'
#' @param file Character. Path to write.
#' @param data Data frame.
#' @param format \code{"csv"} or \code{"xlsx"}.
#' @param about List from \code{export_about()}.
#'
#' @return Invisibly \code{NULL}.
#' @keywords internal
write_data_file <- function(file, data, format, about) {
  switch(format,
    csv = utils::write.csv(data, file, row.names = FALSE, na = ""),
    xlsx = writexl::write_xlsx(
      list(Data = data, `About this data` = export_about_frame(about)),
      path = file
    ),
    stop(sprintf("Unknown data format: \"%s\".", format), call. = FALSE)
  )
  invisible(NULL)
}


.EXPORT_REGISTRY_KEY <- ".phs_export_registry"
.EXPORT_PREVIEW_ROWS <- 10L


#' Record a component that offers downloads
#'
#' @description
#' Each entry is an environment so the prepare step can store the path of
#' the file it wrote where the component's download handler reads it.
#'
#' @param session Shiny session.
#' @param component_id Character. The namespaced component id, the same
#'   string the dialog sends.
#' @param entry Environment with \code{kind}, \code{engine},
#'   \code{allow_all_rows}, \code{get_data}, \code{get_all_data},
#'   \code{render_func}, \code{about} (a function of \code{rows}),
#'   \code{set_ctx} and \code{prepared}.
#'
#' @return Invisibly \code{entry}.
#' @keywords internal
register_export <- function(session, component_id, entry) {
  registry <- session$userData[[.EXPORT_REGISTRY_KEY]] %||% list()
  registry[[component_id]] <- entry
  session$userData[[.EXPORT_REGISTRY_KEY]] <- registry
  invisible(entry)
}


#' Folder for this session's prepared files
#'
#' @description
#' Created on first use and deleted when the session ends, so prepared files
#' never outlive the reader who asked for them.
#'
#' @param session Shiny session.
#' @return Character path.
#' @keywords internal
export_session_dir <- function(session) {
  dir <- session$userData$.phs_export_dir
  if (!is.null(dir)) {
    return(dir)
  }
  dir <- tempfile("phs-export-")
  dir.create(dir)
  session$userData$.phs_export_dir <- dir
  session$onSessionEnded(function() unlink(dir, recursive = TRUE))
  dir
}


#' Prepare a file for the download dialog
#'
#' @param request List from the browser with \code{request_id},
#'   \code{component} and \code{settings}.
#' @param session Shiny session.
#'
#' @return A reply list for the \code{phs-export-ready} message.
#' @keywords internal
prepare_export <- function(request, session) {
  reply <- list(request_id = request$request_id, component = request$component)
  refuse <- function(message) c(reply, list(ok = FALSE, message = message))

  component <- request$component
  entry <- if (is.character(component) && length(component) == 1L) {
    (session$userData[[.EXPORT_REGISTRY_KEY]] %||% list())[[component]]
  }
  if (is.null(entry)) {
    return(refuse("This download is no longer available. Reload the page and try again."))
  }

  target <- list(
    kind = entry$kind, engine = entry$engine,
    allow_all_rows = entry$allow_all_rows, svg_available = export_svg_available()
  )
  settings <- tryCatch(
    check_export_settings(request$settings, target),
    phs_export_refused = function(e) e
  )
  if (inherits(settings, "phs_export_refused")) {
    return(refuse(conditionMessage(settings)))
  }
  if (identical(settings$what, "image") && identical(entry$engine, "plotly")) {
    return(refuse("This chart's image is made in your browser."))
  }

  # Everything from here on can fail in ways the caller does not control
  # (a data source erroring, a req() inside get_data() raising a silent
  # validation failure), and any of it running unguarded would either end
  # the reader's session or leave the dialog waiting for a reply that
  # never comes. One tryCatch around the whole thing means every failure
  # reaches the reader as a plain refusal instead.
  tryCatch(
    {
      entry$set_ctx()
      data <- shiny::isolate(
        if (identical(settings$rows, "all")) entry$get_all_data() else entry$get_data()
      )
      about <- entry$about(settings$rows)

      # Filed under the component as well as the file name, so two
      # components preparing a file with the same name in one session
      # cannot overwrite each other's file while the reader is deciding
      # between them. The name served to the reader is settings$filename
      # alone.
      component_dir <- file.path(
        export_session_dir(session), export_file_stem(component, fallback = "component")
      )
      dir.create(component_dir, showWarnings = FALSE)
      path <- file.path(component_dir, settings$filename)

      if (identical(settings$what, "image")) {
        write_chart_image(
          path, entry$render_func, data, settings$format,
          settings$width, settings$height,
          about = if (isTRUE(settings$annotate)) about
        )
      } else {
        write_data_file(path, data, settings$format, about)
      }

      entry$prepared <- list(path = path, filename = settings$filename)

      n_rows <- if (is.data.frame(data)) nrow(data) else 0L
      row_counts <- NULL
      if (identical(settings$what, "data")) {
        shown <- if (identical(settings$rows, "shown")) {
          n_rows
        } else {
          nrow(shiny::isolate(entry$get_data()))
        }
        row_counts <- list(shown = shown)
        if (isTRUE(entry$allow_all_rows)) {
          row_counts$all <- if (identical(settings$rows, "all")) {
            n_rows
          } else {
            nrow(shiny::isolate(entry$get_all_data()))
          }
        }
      }

      c(reply, list(
        ok = TRUE,
        filename = settings$filename,
        rows = as.integer(n_rows),
        row_counts = if (!is.null(row_counts)) lapply(row_counts, as.integer),
        preview = if (identical(settings$what, "data")) export_preview(data)
      ))
    },
    phs_export_draw_failed = function(e) {
      # Passed as a cli value, not spliced into the template. A stray
      # brace in an upstream conditionMessage() would otherwise be
      # parsed as a placeholder of its own. See dev_inform().
      # nolint next: object_usage_linter. Read by the "{msg}" template below.
      msg <- conditionMessage(e)
      dev_inform("{msg}", .id = "phs_export_draw")
      refuse("The chart could not be drawn at this size.")
    },
    # req(FALSE) and similar validation failures raise this class rather
    # than a plain error, and carry no message worth reporting, but they
    # still need a reply so the dialog does not hang waiting for one.
    shiny.silent.error = function(e) {
      refuse("The file could not be prepared.")
    },
    error = function(e) {
      # Same cli value precaution as above, for the same reason. See
      # dev_inform().
      # nolint next: object_usage_linter. Read by the "{msg}" template below.
      msg <- conditionMessage(e)
      dev_inform("{msg}", .id = "phs_export_write")
      refuse("The file could not be prepared.")
    }
  )
}


# The first rows as plain strings. The browser writes them with textContent,
# never as markup.
export_preview <- function(data) {
  head_rows <- utils::head(data, .EXPORT_PREVIEW_ROWS)
  list(
    columns = names(head_rows),
    rows = lapply(seq_len(nrow(head_rows)), function(i) {
      unname(vapply(head_rows[i, , drop = FALSE], function(v) {
        if (is.na(v)) "" else format(v)
      }, character(1)))
    }),
    total = nrow(data)
  )
}


#' Register a table or chart with the download dialog
#'
#' @description
#' Called by \code{\link{build_data_component_server}()}. Records the
#' component and registers the download handler behind its hidden link. The
#' handler serves whichever file the prepare step last wrote.
#'
#' @keywords internal
register_component_export <- function(x, kind, component_id, context_comp,
                                      get_data, get_outcomes, set_page_ctx,
                                      input, output, session) {
  entry <- new.env(parent = emptyenv())
  entry$kind <- kind
  entry$engine <- x$engine
  entry$allow_all_rows <- isTRUE(x$download_all_rows)
  entry$get_data <- get_data
  entry$get_all_data <- function() resolve_component_data(x$data)
  entry$render_func <- x$render_func
  entry$set_ctx <- set_page_ctx
  entry$prepared <- NULL
  entry$about <- function(rows) {
    comp_descs <- if (!is.null(context_comp$component_id)) {
      session$userData[[paste0(context_comp$component_id, "_filter_descriptors")]]
    }
    desc_map <- build_filter_descriptor_map(
      session, context_comp$filter_descriptors, comp_descs
    )
    outcomes <- if (identical(rows, "all") || is.null(get_outcomes)) {
      list()
    } else {
      shiny::isolate(get_outcomes())
    }
    export_about(
      title = if (identical(kind, "table")) x$caption else x$title,
      subtitle = x$subtitle,
      metadata = x$metadata,
      filter_lines = export_filter_lines(outcomes, desc_map),
      rows = rows
    )
  }
  register_export(session, session$ns(component_id), entry)

  output_id <- paste0(component_id, "_export")
  output[[output_id]] <- shiny::downloadHandler(
    filename = function() entry$prepared$filename %||% "download",
    content = function(file) {
      if (is.null(entry$prepared)) stop("No file has been prepared.")
      file.copy(entry$prepared$path, file, overwrite = TRUE)
    }
  )
  # The link is never shown, so it must not wait to become visible before
  # Shiny gives it an address.
  shiny::outputOptions(output, output_id, suspendWhenHidden = FALSE)
  invisible(entry)
}


#' The Download button for a chart or table
#'
#' @param namespaced_id Character. The component's namespaced id.
#' @param kind \code{"chart"} or \code{"table"}.
#' @param x The descriptor.
#'
#' @return A tag list: the button, then the hidden download link the dialog
#'   fetches prepared files through.
#' @keywords internal
build_export_button <- function(namespaced_id, kind, x) {
  title <- if (identical(kind, "table")) x$caption else x$title
  fallback <- if (identical(kind, "table")) "data" else "chart"
  alt <- if (identical(kind, "chart") && !(length(x$alt_text) == 1L && is.na(x$alt_text))) {
    x$alt_text
  }
  htmltools::tagList(
    htmltools::tags$button(
      type = "button",
      class = "btn btn-sm btn-outline-secondary phs-download-btn",
      `aria-haspopup` = "dialog",
      `data-phs-export` = namespaced_id,
      `data-phs-export-kind` = kind,
      `data-phs-export-engine` = x$engine,
      `data-phs-export-stem` = export_file_stem(title, fallback = fallback),
      `data-phs-export-title` = title,
      `data-phs-export-subtitle` = x$subtitle,
      `data-phs-export-source` = x$metadata$source,
      `data-phs-export-alt` = alt,
      `data-phs-export-all-rows` = if (isTRUE(x$download_all_rows)) "true" else "false",
      `data-phs-export-svg` = if (export_svg_available()) "true" else "false",
      bsicons::bs_icon("download"),
      htmltools::tags$span("Download")
    ),
    htmltools::tags$a(
      id = paste0(namespaced_id, "_export"),
      class = "shiny-download-link phs-export-link phs-hidden",
      href = "",
      download = NA,
      tabindex = "-1",
      `aria-hidden` = "true"
    )
  )
}


#' The download dialog
#'
#' @description
#' One dialog per app, filled from the pressed button's data attributes by
#' \code{phs-export-dialog.js}. Fields the current export does not use are
#' hidden by the script with \code{.phs-hidden}.
#'
#' @return A tag.
#' @keywords internal
build_export_dialog <- function() {
  radio <- function(name, value, label, checked = FALSE) {
    id <- paste0("phs-export-", name, "-", value)
    htmltools::tags$div(
      class = "form-check",
      htmltools::tags$input(
        class = "form-check-input", type = "radio", name = paste0("phs-export-", name),
        id = id, value = value, checked = if (checked) NA
      ),
      htmltools::tags$label(class = "form-check-label", `for` = id, label)
    )
  }
  field <- function(name, legend, ...) {
    htmltools::tags$fieldset(
      class = "phs-export-field", `data-phs-export-field` = name,
      htmltools::tags$legend(class = "phs-export-legend", legend),
      ...
    )
  }

  htmltools::tags$div(
    class = "modal fade", id = "phs-export-dialog", tabindex = "-1",
    role = "dialog", `aria-modal` = "true",
    `aria-labelledby` = "phs-export-dialog-title",
    htmltools::tags$div(
      class = "modal-dialog modal-lg modal-dialog-scrollable",
      htmltools::tags$div(
        class = "modal-content phs-modal phs-export-dialog",
        htmltools::tags$div(
          class = "modal-header",
          htmltools::tags$h2(
            class = "modal-title phs-modal-title", id = "phs-export-dialog-title", "Download"
          ),
          htmltools::tags$button(
            type = "button", class = "btn-close",
            `data-bs-dismiss` = "modal", `aria-label` = "Close"
          )
        ),
        htmltools::tags$div(
          class = "modal-body phs-export-body",
          htmltools::tags$form(
            class = "phs-export-form", novalidate = NA,
            field(
              "what", "What to download",
              radio("what", "image", "Image", checked = TRUE),
              radio("what", "data", "Data")
            ),
            field(
              "image-format", "Format",
              radio("image-format", "png", "PNG", checked = TRUE),
              radio("image-format", "svg", "SVG")
            ),
            field(
              "data-format", "Format",
              radio("data-format", "csv", "CSV", checked = TRUE),
              radio("data-format", "xlsx", "Excel")
            ),
            field(
              "size", "Size",
              htmltools::tags$label(class = "form-label", `for` = "phs-export-size", "Image size"),
              htmltools::tags$select(
                class = "form-select", id = "phs-export-size",
                htmltools::tags$option(value = "screen", selected = NA, "As on screen"),
                htmltools::tags$option(value = "document", "Document (1600 \u00d7 900)"),
                htmltools::tags$option(value = "slide", "Slide (1920 \u00d7 1080)"),
                htmltools::tags$option(value = "square", "Square (1080 \u00d7 1080)"),
                htmltools::tags$option(value = "custom", "Custom")
              ),
              htmltools::tags$div(
                class = "phs-export-custom-size phs-hidden",
                htmltools::tags$label(
                  class = "form-label", `for` = "phs-export-width", "Width in pixels"
                ),
                htmltools::tags$input(
                  class = "form-control", type = "number", id = "phs-export-width",
                  min = 300, max = 4000, step = 1
                ),
                htmltools::tags$label(
                  class = "form-label", `for` = "phs-export-height", "Height in pixels"
                ),
                htmltools::tags$input(
                  class = "form-control", type = "number", id = "phs-export-height",
                  min = 300, max = 4000, step = 1
                )
              )
            ),
            htmltools::tags$div(
              class = "form-check phs-export-field", `data-phs-export-field` = "annotate",
              htmltools::tags$input(
                class = "form-check-input", type = "checkbox",
                id = "phs-export-annotate", checked = NA
              ),
              htmltools::tags$label(
                class = "form-check-label", `for` = "phs-export-annotate",
                "Include title and source"
              )
            ),
            field(
              "rows", "Rows",
              radio("rows", "shown", "Rows as shown", checked = TRUE),
              radio("rows", "all", "All rows")
            ),
            htmltools::tags$div(
              class = "phs-export-field", `data-phs-export-field` = "filename",
              htmltools::tags$label(
                class = "form-label", `for` = "phs-export-filename", "File name"
              ),
              htmltools::tags$div(
                class = "input-group",
                htmltools::tags$input(
                  class = "form-control", type = "text", id = "phs-export-filename",
                  maxlength = 100, autocomplete = "off"
                ),
                htmltools::tags$span(class = "input-group-text phs-export-extension", ".png")
              ),
              htmltools::tags$p(class = "form-text phs-export-location", "")
            )
          ),
          htmltools::tags$section(
            class = "phs-export-preview", `aria-labelledby` = "phs-export-preview-heading",
            htmltools::tags$h3(
              class = "phs-export-preview-heading", id = "phs-export-preview-heading", "Preview"
            ),
            htmltools::tags$div(class = "phs-export-preview-body")
          ),
          htmltools::tags$p(class = "phs-export-status", role = "status", `aria-live` = "polite")
        ),
        htmltools::tags$div(
          class = "modal-footer",
          htmltools::tags$button(
            type = "button", class = "btn btn-outline-secondary",
            `data-bs-dismiss` = "modal", "Cancel"
          ),
          htmltools::tags$button(
            type = "button", class = "btn btn-primary phs-export-save", disabled = NA, "Save"
          )
        )
      )
    ),
    phs_export_dialog_dependency()
  )
}


#' htmlDependency for the download dialog script
#' @return An \code{htmlDependency}.
#' @keywords internal
phs_export_dialog_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-export-dialog",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-export-dialog.js",
    all_files = FALSE
  )
}
