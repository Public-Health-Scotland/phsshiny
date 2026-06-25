# Table-engine
#
# Every data table in phsshiny is rendered through the two helpers in this
# file rather than calling an engine directly. DT is the only supported
# engine just now, but isolating the engine-specific lines here means a future
# engine (reactable, gt, ...) is added as one `switch(engine, ...)` branch
# instead of edits spread across the materialisers.
#
# Rendering defaults to client-side (`server = FALSE`). Server-side DT
# registers a per-session Ajax data object whose `dataobj` endpoint reverse
# proxies (Posit Workbench / Connect, load balancers) fail to route. The
# browser then reports "DataTables ... Ajax error". Client-side processing
# serialises the rows into the page, so there is no Ajax round-trip and the
# whole proxy failure class disappears. `server = TRUE` remains available for
# supporting large server-side table rendering using other engines later.


#' Table output placeholder for the active engine (in development)
#'
#' @description
#' UI counterpart to \code{\link{phs_render_table}()}. Returns the output
#' placeholder for the active table engine. The sole call site for table
#' UI construction, so a new engine swaps its output binding here once.
#'
#' @param id Character. The (already namespaced) output id.
#' @param engine Character. Table engine. Only \code{"dt"} is supported today.
#'
#' @return An htmltools tag for the table output.
#' @keywords internal
phs_table_output <- function(id, engine = "dt") {
  switch(
    engine,
    dt = DT::DTOutput(id),
    stop(sprintf("Unknown table engine: \"%s\".", engine), call. = FALSE)
  )
}


#' Render a data table through the active engine (in development)
#'
#' @description
#' Single seam over table rendering. Reads the data via \code{data_fn}
#' inside the render expression (so reactivity is preserved), builds engine
#' options via \code{options_fn}, and renders through the active engine.
#'
#' Client-side rendering (\code{server = FALSE}, the default) is required
#' behind reverse proxies. \code{server = TRUE} opts a single table into
#' server-side processing but is reliant on the server just now.
#'
#' @param output The Shiny \code{output} object.
#' @param id Character. The (already namespaced) output id to assign.
#' @param data_fn Function returning the data frame to render. Called inside
#'   the render expression so it tracks reactive dependencies.
#' @param options_fn Function mapping the data frame to a DT options list.
#'   Defaults to \code{\link{build_dt_options}()} with package defaults.
#' @param server Logical. \code{FALSE} (default) renders client-side.
#' @param engine Character. Table engine. Only \code{"dt"} today.
#' @param escape Logical. Forwarded to \code{DT::datatable(escape = )}.
#' @param suspend_when_hidden Logical. Forwarded to
#'   \code{shiny::outputOptions(suspendWhenHidden = )}. \code{FALSE} keeps a
#'   table inside a hidden tab up to date.
#' @param set_ctx Optional function called at the top of the render
#'   expression (used to set the render-time page context).
#'
#' @return Invisibly \code{NULL} - called for the side effect of assigning
#'   \code{output[[id]]}.
#' @keywords internal
phs_render_table <- function(output, id, data_fn, options_fn = NULL,
                             server = FALSE, engine = "dt", escape = FALSE,
                             suspend_when_hidden = TRUE, set_ctx = NULL) {
  if (!identical(engine, "dt")) {
    stop(sprintf("Unknown table engine: \"%s\".", engine), call. = FALSE)
  }
  if (is.null(options_fn)) {
    options_fn <- function(data) build_dt_options(data)
  }

  output[[id]] <- DT::renderDT(server = server, {
    if (!is.null(set_ctx)) set_ctx()
    data_value <- data_fn()
    if (isFALSE(server)) warn_large_client_table(data_value)
    DT::datatable(
      data_value,
      options   = options_fn(data_value),
      class     = "table phs-data-table",
      rownames  = FALSE,
      escape    = escape,
      selection = "none"
    )
  })

  # Guard: in unit tests `output` is a plain list, not a shinyoutput.
  if (inherits(output, "shinyoutput")) {
    shiny::outputOptions(output, id, suspendWhenHidden = suspend_when_hidden)
  }

  invisible(NULL)
}


#' Warn when a large table renders client-side (in development)
#'
#' @description
#' Client-side rendering serialises every row into the page payload. For
#' typical publication tables that is fine, for very large tables it is
#' worth pre-aggregating or review side-side options. This emits a
#' dev-mode-only diagnostic above \code{threshold} rows.
#'
#' @param data A data frame (silently ignored if not).
#' @param threshold Integer row count above which to warn.
#' @keywords internal
warn_large_client_table <- function(data, threshold = 5000L) {
  if (!is.data.frame(data) || nrow(data) <= threshold) {
    return(invisible())
  }
  phs_dev_inform(c(
    "!" = "A phs_table is rendering {nrow(data)} rows client-side.",
    "i" = paste(
      "Client-side rendering serialises every row into the page, which can",
      "be slow for very large tables."
    ),
    "i" = paste(
      "Pre-aggregate the data, or set `server = TRUE` (which requires the",
      "app to be served without a normalising proxy such as Workbench)."
    )
  ))
}
