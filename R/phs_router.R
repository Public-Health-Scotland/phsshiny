#' Router URL Hash Sync
#'
#' @description
#' Provides URL hash-based routing for PHS apps. When users navigate
#' between pages, the browser URL updates to reflect the current page
#' (e.g., `#/vaccination-uptake`). The home page uses `/#` (bare hash,
#' no path segment). Users can bookmark or share URLs that link directly
#' to a specific page. Browser back/forward navigation is also supported.
#'
#' This is automatically included in all PHS apps built via
#' \code{phs_publication()} or \code{phs_data_explorer()}.
#'
#' @keywords internal
#' @name phs-router
NULL

#' htmlDependency for Router JS
#'
#' @return An \code{htmltools::htmlDependency} for the router script.
#' @keywords internal
phs_router_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-router",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-router.js",
    all_files = FALSE
  )
}
