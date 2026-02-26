#' Filter Accordion JavaScript Dependency
#'
#' @description
#' Attaches the filter accordion JavaScript to the UI. Handles:
#' \itemize{
#'   \item Summary bar show/hide on Bootstrap accordion collapse events
#'   \item Collapse accordion on tab change
#'   \item Select All / Deselect All for multi-select filters
#' }
#'
#' Bootstrap 5 handles accordion open/close natively; no custom JS needed
#' for that behaviour.
#'
#' @return An \code{htmltools::htmlDependency} object.
#'
#' @keywords internal
phs_filter_accordion_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-filter-accordion",
    version = utils::packageVersion("phsshiny"),
    package = "phsshiny",
    src = "www/js",
    script = "phs-filter-accordion.js"
  )
}
