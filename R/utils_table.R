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
#' UI counterpart to \code{\link{render_table}()}. Returns the output
#' placeholder for the active table engine. The sole call site for table
#' UI construction, so a new engine swaps its output binding here once.
#'
#' @param id Character. The (already namespaced) output id.
#' @param engine Character. Table engine. Only \code{"dt"} is supported today.
#'
#' @return An htmltools tag for the table output.
#' @keywords internal
build_table_output <- function(id, engine = "dt") {
  switch(engine,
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
#'   When \code{server = TRUE} the seam sets \code{searching} to
#'   \code{FALSE} and removes the search box from \code{dom} whatever
#'   this function returns.
#' @param server Logical. \code{FALSE} (default) renders client-side.
#' @param engine Character. Table engine. Only \code{"dt"} today.
#' @param escape Logical. Forwarded to \code{DT::datatable(escape = )}.
#'   \code{TRUE} by default, so markup in a free-text column renders as
#'   text rather than running on the page.
#' @param set_ctx Optional function called at the top of the render
#'   expression (used to set the render-time page context).
#'
#' @return Invisibly \code{NULL} - called for the side effect of assigning
#'   \code{output[[id]]}.
#' @keywords internal
render_table <- function(output, id, data_fn, options_fn = NULL,
                         server = FALSE, engine = "dt", escape = TRUE,
                         set_ctx = NULL) {
  if (!identical(engine, "dt")) {
    stop(sprintf("Unknown table engine: \"%s\".", engine), call. = FALSE)
  }
  if (is.null(options_fn)) {
    options_fn <- function(data) build_dt_options(data)
  }

  # Sideways scrolling belongs to the engine rather than to the descriptor,
  # so it is set here for every table instead of in the options builder.
  # The engine puts the table in a scrolling box of its own and leaves the
  # row count and the pagination outside it, so a table wider than its card
  # moves without taking its controls with it. A table that fits shows no
  # scrollbar.
  base_options_fn <- options_fn
  options_fn <- function(data) {
    opts <- base_options_fn(data)
    opts$scrollX <- TRUE
    opts
  }

  # Server-side processing sends the search box's text to the server on
  # every keystroke. No end-user free text reaches server processing until
  # a sanitisation seam exists, so searching is forced off here regardless
  # of what the options function asked for.
  if (isTRUE(server)) {
    user_options_fn <- options_fn
    options_fn <- function(data) {
      opts <- user_options_fn(data)
      if (isTRUE(opts$searching)) {
        dev_inform(c(
          "!" = "Search is unavailable for a server-side table.",
          "i" = "Set server = FALSE to search in the browser."
        ), .id = "phs_table_server_search")
      }
      opts$searching <- FALSE
      # build_dt_options() only ever emits dom strings made of the letters
      # t, i, p and f, so removing the letter here cannot touch a quoted
      # wrapper class such as `<"top-filter">`. An options function that
      # introduces a dom string with such a wrapper must strip the "f"
      # token itself.
      if (!is.null(opts$dom)) opts$dom <- gsub("f", "", opts$dom, fixed = TRUE)
      opts
    }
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
  dev_inform(c(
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
