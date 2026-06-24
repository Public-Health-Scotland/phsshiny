#' Route descriptors
#'
#' @description
#' Declarative route descriptors for mapping URL paths to pages with optional
#' role-based access control. Used with \code{build_app_core()} via the
#' \code{routes} parameter.
#'
#' @name phs-route
#' @keywords internal
NULL


#' Define a route
#'
#' @description
#' Creates a route descriptor mapping a URL path pattern to a page ID.
#' Route params are extracted from path segments prefixed with \code{:}
#' (e.g., \code{"/products/:slug"}).
#'
#' @param path Character. URL path pattern. May contain \code{:param}
#'   placeholders for dynamic segments, e.g., \code{"/products/:slug"}.
#'   Leading slash is optional.
#' @param page Character. The page ID this route maps to (must match the
#'   \code{id} of a \code{phs_page()} descriptor).
#' @param role Character vector or \code{NULL}. Required role(s) to access
#'   this route. \code{NULL} means no restriction. Role enforcement is
#'   applied after Step 4 (Auth) is wired in.
#'
#' @return A \code{phs_route} descriptor (list with class
#'   \code{c("phs_route", "phs_descriptor")}).
#'
#' @family pages
#' @export
#'
#' @examples
#' phs_route("/products/:slug", page = "products")
#' phs_route("/", page = "home")
phs_route <- function(path, page, role = NULL) {
  validate_string(path, "path")
  validate_string(page, "page")
  if (!is.null(role)) {
    if (!is.character(role)) stop("`role` must be a character vector or NULL", call. = FALSE)
  }

  # Normalise: strip leading slash for storage, add back for display
  path <- sub("^/+", "", path)

  structure(
    list(path = path, page = page, role = role),
    class = c("phs_route", "phs_descriptor")
  )
}


#' Match a path against route descriptors
#'
#' @description
#' Matches a URL path string against a list of \code{phs_route} descriptors.
#' Returns a list with \code{route} (matched route or NULL) and \code{params}
#' (named list of extracted path parameters).
#'
#' @param path Character. The URL path to match (without leading slash).
#' @param routes List of \code{phs_route} descriptors.
#'
#' @return A list with fields:
#'   \describe{
#'     \item{route}{The matched \code{phs_route}, or \code{NULL} if no match.}
#'     \item{params}{Named list of extracted path parameters.}
#'   }
#'
#' @keywords internal
match_route <- function(path, routes) {
  if (!length(routes)) return(list(route = NULL, params = list()))

  path_parts <- strsplit(path, "/", fixed = TRUE)[[1]]

  for (route in routes) {
    pattern_parts <- strsplit(route$path, "/", fixed = TRUE)[[1]]
    if (length(pattern_parts) != length(path_parts)) next

    params <- list()
    matched <- TRUE
    for (i in seq_along(pattern_parts)) {
      pp <- pattern_parts[[i]]
      if (startsWith(pp, ":")) {
        # Dynamic segment: capture value
        params[[sub("^:", "", pp)]] <- path_parts[[i]]
      } else if (pp != path_parts[[i]]) {
        matched <- FALSE
        break
      }
    }

    if (matched) return(list(route = route, params = params))
  }

  list(route = NULL, params = list())
}


#' Extract route parameters from a URL path
#'
#' @description
#' Convenience wrapper around \code{match_route()} for extracting named
#' parameters from a URL path given a route pattern.
#'
#' @param path Character. The URL path (without leading slash).
#' @param pattern Character. Route pattern string (same format as \code{phs_route()}).
#'
#' @return Named character vector of extracted parameters (empty if no match).
#'
#' @keywords internal
extract_route_params <- function(path, pattern) {
  route <- phs_route(pattern, page = "dummy")
  result <- match_route(path, list(route))
  result$params
}


#' Programmatic navigation
#'
#' @description
#' Navigates to a page URL from within a Shiny server function.
#' Sends a custom message to the router JS to update the URL and navigate.
#'
#' @param path Character. The page ID or path to navigate to.
#' @param query Named list. Optional query parameters to append.
#' @param session Shiny session.
#'
#' @family pages
#' @export
phs_navigate <- function(path, query = NULL,
                          session = shiny::getDefaultReactiveDomain()) {
  validate_string(path, "path")
  if (!is.null(session)) {
    session$sendCustomMessage("phs-navigate", list(
      path = path,
      query = if (!is.null(query)) as.list(query) else list()
    ))
  }
  invisible(NULL)
}


#' Navigate back
#'
#' @description
#' Navigates to the previous browser history entry. Equivalent to clicking
#' the browser back button.
#'
#' @param session Shiny session.
#'
#' @family pages
#' @export
phs_navigate_back <- function(session = shiny::getDefaultReactiveDomain()) {
  if (!is.null(session)) {
    session$sendCustomMessage("phs-navigate-back", list())
  }
  invisible(NULL)
}
