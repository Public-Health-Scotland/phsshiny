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

#' Resolve the page a session opened on
#'
#' @description
#' Turns the URL hash a browser session started with into the id of the
#' page it names, using the route registry that
#' \code{\link{build_route_registry}()} built. The hash carries the page's
#' route (the readable path shown in the address bar), which may differ
#' from its id, so the lookup goes through the registry rather than
#' treating the path as the id. A route that is not in the registry, a
#' hash in any other shape, or no hash at all resolves to the first page,
#' which is the tab the page shows before anything else runs.
#'
#' The client does the same resolution in \code{phs-router.js} to switch
#' the tab before Shiny binds its outputs. This copy exists so the server
#' can confirm the choice from the same hash and correct the tab when the
#' client did not switch it.
#'
#' @param hash Character. The value of
#'   \code{session$clientData$url_hash_initial}, or \code{NULL}.
#' @param registry Named list, \code{page_id -> route}, in navigation
#'   order with the first page first.
#' @return A single page id, or \code{NULL} when the registry is empty.
#' @keywords internal
resolve_entry_page <- function(hash, registry) {
  if (!length(registry)) {
    return(NULL)
  }
  ids <- names(registry)
  default <- ids[[1L]]
  if (!is.character(hash) || length(hash) != 1L || !startsWith(hash, "#/")) {
    return(default)
  }
  # Everything after the route is page-scoped detail. A "?" starts query
  # parameters and a second "#" starts a section anchor.
  path <- sub("[?#].*$", "", substring(hash, 3L))
  if (!nzchar(path)) {
    return(default)
  }
  # The hash is typed by whoever built the link, not validated before it
  # reaches here. A value the decoder cannot handle (a stray "%" or a
  # byte sequence with an embedded nul) resolves to the first page rather
  # than raising past this point and ending the session.
  decoded <- tryCatch(
    suppressWarnings(utils::URLdecode(path)),
    error = function(e) NULL
  )
  if (is.null(decoded)) {
    return(default)
  }
  path <- decoded
  routes <- vapply(registry, as.character, character(1))
  by_route <- ids[match(path, routes)]
  if (!is.na(by_route)) {
    return(by_route)
  }
  # A hand-built link may carry the id itself rather than its route.
  if (path %in% ids) {
    return(path)
  }
  default
}
