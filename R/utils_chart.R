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

