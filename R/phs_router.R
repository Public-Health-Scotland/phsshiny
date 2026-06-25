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

#' htmlDependency for Router JS (in development)
#'
#' @description
#' Returns the router script dependency. When a \code{registry} is supplied
#' it is serialised to JSON and embedded as an inline
#' \code{<script type="application/json" id="phs-route-registry">} in the
#' page head, where the router reads it at init. The registry maps each
#' id-safe \code{page_id} to its URL route, so the router translates
#' between the two by lookup rather than string manipulation.
#'
#' @param registry Named list mapping \code{page_id} to route path, or
#'   \code{NULL} (no registry emitted).
#' @return An \code{htmltools::htmlDependency} for the router script.
#' @keywords internal
phs_router_dependency <- function(registry = NULL) {
  head <- NULL
  if (!is.null(registry)) {
    json <- if (length(registry)) {
      as.character(jsonlite::toJSON(registry, auto_unbox = TRUE))
    } else {
      "{}"
    }
    head <- sprintf(
      '<script type="application/json" id="phs-route-registry">%s</script>',
      json
    )
  }
  htmltools::htmlDependency(
    name = "phs-router",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-router.js",
    head = head,
    all_files = FALSE
  )
}


#' Build the page-id to route registry (in development)
#'
#' @description
#' Flattens materialised page results into a named list mapping each
#' navigable \code{page_id} to its URL route. Topics (which return
#' \code{child_pages} and are not themselves navigation targets) are
#' recursed into, not registered. Pages without an explicit route fall
#' back to their \code{page_id}.
#'
#' @param results A list of materialised page results.
#' @return Named list, \code{page_id -> route}.
#' @keywords internal
build_route_registry <- function(results) {
  entries <- list()
  for (r in results) {
    if (!is.null(r$child_pages)) {
      entries <- c(entries, build_route_registry(r$child_pages))
    } else if (!is.null(r$page_id)) {
      entries[[r$page_id]] <- r$route %||% r$page_id
    }
  }
  entries
}
