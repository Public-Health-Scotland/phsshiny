# Chart-engine seam
#
# Every chart in phsshiny renders through the helpers in this file rather than
# calling a plotting backend directly. "plot" (base R or ggplot2, via
# shiny::renderPlot) and "plotly" are the current engines. Isolating here
# means an expansion is added as one `switch(engine, ...)` statement
# rather than logic spread across the chart materialiser.
#
# The engine is resolved from the descriptor's explicit `engine` argument.
# It is not detected from the function's return value, because the
# output placeholder is built when the UI is assembled, before the function
# has run. When a visualisation package returns objects of a
# known class, class-based detection can be added here as an additive third
# path without touching the materialiser.


#' Chart output placeholder for the active engine (in development)
#'
#' @description
#' UI counterpart to \code{\link{render_chart}()}. Returns the output
#' placeholder for the active chart engine. The sole call site for chart UI
#' construction, so a new engine adds its output binding here once.
#'
#' @param id Character. The (already namespaced) output id.
#' @param engine Character. Chart engine, \code{"plot"} or \code{"plotly"}.
#' @param height Character. CSS height of the chart area.
#'
#' @return An htmltools tag for the chart output.
#' @keywords internal
build_chart_output <- function(id, engine = "plot", height = "400px") {
  switch(engine,
    plot = shiny::plotOutput(id, height = height),
    plotly = {
      if (!requireNamespace("plotly", quietly = TRUE)) {
        stop(
          paste0(
            "Package 'plotly' is required for phs_chart(engine = \"plotly\"). ",
            "Install it with: install.packages(\"plotly\")."
          ),
          call. = FALSE
        )
      }
      plotly::plotlyOutput(id, height = height)
    },
    stop(sprintf("Unknown chart engine: \"%s\".", engine), call. = FALSE)
  )
}


#' Render a chart through the active engine (in development)
#'
#' @description
#' Single seam over chart rendering. Reads the data via \code{data_fn} inside
#' the render expression (so reactivity is preserved), shows a friendly
#' message in place of the chart when the filtered data is empty, then draws
#' through the active engine.
#'
#' @param output The Shiny \code{output} object.
#' @param id Character. The (already namespaced) output id to assign.
#' @param data_fn Function returning the data frame to draw. Called inside the
#'   render expression so it tracks reactive dependencies.
#' @param render_func Function. Draws the chart from the filtered data, passed
#'   as its only argument.
#' @param engine Character. Chart engine, \code{"plot"} or \code{"plotly"}.
#' @param alt_text Character. Alt text for the static plot. Ignored by plotly,
#'   which carries its own accessibility layer.
#' @param set_ctx Optional function called at the top of the render expression
#'   (used to set the render-time page context).
#'
#' @return Invisibly \code{NULL} - called for the side effect of assigning
#'   \code{output[[id]]}.
#' @keywords internal
render_chart <- function(output, id, data_fn, render_func,
                         engine = "plot", alt_text = "", set_ctx = NULL) {
  draw <- function() {
    if (!is.null(set_ctx)) set_ctx()
    data <- data_fn()
    phs_require_data(data) # short-circuits to a message when empty
    render_func(data)
  }

  switch(engine,
    plot = {
      output[[id]] <- shiny::renderPlot(draw(), alt = alt_text)
    },
    plotly = {
      output[[id]] <- plotly::renderPlotly(draw())
    },
    stop(sprintf("Unknown chart engine: \"%s\".", engine), call. = FALSE)
  )

  invisible(NULL)
}


#' Export control for a chart (in development)
#'
#' @description
#' Builds the "Export image" control for the active chart engine, the
#' download counterpart to \code{\link{build_chart_output}()}.
#'
#' Static charts are redrawn on the server into a PNG, so the control is a
#' Shiny download link served by \code{\link{write_chart_png}()}. Plotly
#' charts are already drawn in the reader's browser, so the control is a
#' plain button that asks plotly to write the image there. That path needs
#' no browser or document converter on the server, takes no server time, and
#' captures the chart exactly as the reader sees it.
#'
#' @param download_id Character. The (already namespaced) id for the control.
#'   For the plot engine this is the id of the download handler.
#' @param engine Character. Chart engine, \code{"plot"} or \code{"plotly"}.
#' @param chart_output_id Character. The (already namespaced) id of the chart
#'   output, which the browser export reads the drawn chart from.
#' @param file_stem Character. File name without date or extension, from
#'   \code{\link{export_file_stem}()}.
#'
#' @return An htmltools tag.
#' @keywords internal
build_chart_export_control <- function(download_id, engine, chart_output_id,
                                       file_stem) {
  switch(engine,
    plot = build_download_button(
      download_id,
      label = "Export image", icon_name = "image"
    ),
    plotly = htmltools::attachDependencies(
      htmltools::tags$button(
        id = download_id,
        type = "button",
        class = "btn btn-sm btn-outline-secondary phs-download-btn",
        `data-phs-plotly-export` = chart_output_id,
        `data-phs-export-filename` = file_stem,
        bsicons::bs_icon("image"),
        htmltools::tags$span("Export image")
      ),
      phs_chart_export_dependency()
    ),
    stop(sprintf("Unknown chart engine: \"%s\".", engine), call. = FALSE)
  )
}


#' File name stem for a chart or table export (in development)
#'
#' @description
#' Replaces every character outside letters, digits, underscore and hyphen
#' with an underscore, so the name is safe on every operating system. The
#' server download handlers and the browser export share this rule, so a
#' chart's image and its data carry matching names.
#'
#' @param title Character or \code{NULL}. The component title.
#' @param fallback Character. The stem used when there is no title.
#'
#' @return A single character string.
#' @keywords internal
export_file_stem <- function(title, fallback = "chart") {
  if (is.null(title)) {
    return(fallback)
  }
  gsub("[^A-Za-z0-9_-]", "_", title)
}


#' htmlDependency for the browser chart export
#'
#' @description
#' Provides the script behind the plotly "Export image" button. Uses event
#' delegation on \code{[data-phs-plotly-export]}, so the script is loaded once
#' however many plotly charts an app holds.
#'
#' @return An \code{htmltools::htmlDependency}.
#' @keywords internal
phs_chart_export_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-chart-export",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-chart-export.js",
    all_files = FALSE
  )
}


#' Write a static chart to a PNG file for download (in development)
#'
#' @description
#' Server side of \code{\link{build_chart_export_control}()} for the plot
#' engine. Redraws the chart into a PNG device. An empty filter result
#' becomes a "no data" image so the download is something a user can open
#' rather than a broken file. Plotly charts never reach this function because
#' they export in the browser.
#'
#' @param file Character. The path to write the PNG to.
#' @param render_func Function. Draws the chart from the data.
#' @param data_fn Function returning the data frame to draw.
#'
#' @return Invisibly \code{NULL}.
#' @keywords internal
write_chart_png <- function(file, render_func, data_fn) {
  # An empty filter result becomes a "no data" PNG.
  data <- data_fn()
  if (is.data.frame(data) && nrow(data) == 0) {
    chart_png_placeholder(file, "No data matches the current filters.")
    return(invisible(NULL))
  }

  grDevices::png(file, width = 1200, height = 600, res = 96, bg = "white")
  tryCatch(
    {
      result <- render_func(data)
      # ggplot needs an explicit print to commit to the device. Base R draws
      # as a side effect of the render call.
      if (inherits(result, "ggplot")) {
        print(result)
      } else if (inherits(result, c("grob", "gTree"))) {
        grid::grid.draw(result)
      }
    },
    error = function(e) {
      graphics::plot.new()
      graphics::text(0.5, 0.5, paste("Error exporting chart:", e$message),
        cex = 1.2
      )
    }
  )
  grDevices::dev.off()
  invisible(NULL)
}


# A placeholder PNG carrying a short message, used when there is no data to
# draw.
chart_png_placeholder <- function(file, message) {
  grDevices::png(file, width = 1200, height = 600, res = 96, bg = "white")
  graphics::plot.new()
  graphics::text(0.5, 0.5, message, cex = 1.2)
  grDevices::dev.off()
  invisible(NULL)
}
