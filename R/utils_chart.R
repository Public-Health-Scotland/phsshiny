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


#' Write a chart to a PNG file for download (in development)
#'
#' @description
#' Download counterpart to \code{\link{render_chart}()}. Re-draws the chart
#' into a PNG device. Plotly takes a different path because plotly objects are
#' htmlwidgets rather than base graphics, so \pkg{webshot2} captures them when
#' available. An empty filter result becomes a "no data" image so the download
#' is something a user can open rather than a broken file.
#'
#' @param file Character. The path to write the PNG to.
#' @param render_func Function. Draws the chart from the data.
#' @param data_fn Function returning the data frame to draw.
#' @param engine Character. Chart engine, \code{"plot"} or \code{"plotly"}.
#'
#' @return Invisibly \code{NULL}.
#' @keywords internal
write_chart_png <- function(file, render_func, data_fn, engine = "plot") {
  if (!engine %in% c("plot", "plotly")) {
    stop(sprintf("Unknown chart engine: \"%s\".", engine), call. = FALSE)
  }
  if (identical(engine, "plotly")) {
    if (requireNamespace("webshot2", quietly = TRUE)) {
      tryCatch(
        {
          temp_html <- tempfile(fileext = ".html")
          htmlwidgets::saveWidget(render_func(data_fn()), temp_html)
          webshot2::webshot(temp_html, file, vwidth = 1200, vheight = 600)
          unlink(temp_html)
        },
        error = function(e) {
          chart_png_placeholder(
            file, "Unable to export plotly chart.\nPlease use browser screenshot."
          )
        }
      )
    } else {
      chart_png_placeholder(file, "Install 'webshot2' package for plotly export.")
    }
    return(invisible(NULL))
  }

  # Static engines. An empty filter result becomes a "no data" PNG.
  data <- data_fn()
  if (is.data.frame(data) && nrow(data) == 0) {
    chart_png_placeholder(file, "No data matches the current filters.")
    return(invisible(NULL))
  }

  grDevices::png(file, width = 1200, height = 600, res = 96, bg = "white")
  tryCatch(
    {
      result <- render_func(data)
      # ggplot needs an explicit print to commit to the device; base R draws as
      # a side effect of the render call.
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


# A placeholder PNG carrying a short message, used when a chart cannot be
# exported (missing plotly export dependency, or no data to draw).
chart_png_placeholder <- function(file, message) {
  grDevices::png(file, width = 1200, height = 600, res = 96, bg = "white")
  graphics::plot.new()
  graphics::text(0.5, 0.5, message, cex = 1.2)
  grDevices::dev.off()
  invisible(NULL)
}
