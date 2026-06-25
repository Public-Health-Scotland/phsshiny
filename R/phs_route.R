#' Programmatic navigation
#'
#' @description
#' Helpers for moving between pages from within a Shiny server function.
#' Navigation targets a page by its id-safe \code{page_id}; the router
#' resolves the matching URL route from the route registry. See
#' \code{vignette("navigation-and-routing", package = "phsshiny")}.
#'
#' @name phs-navigate
#' @keywords internal
NULL


#' Programmatic navigation
#'
#' @description
#' Navigates to a page from within a Shiny server function. Sends a custom
#' message to the router JS, which updates the URL to the page's route and
#' switches to it.
#'
#' @param path Character. The \code{page_id} to navigate to (the same id
#'   used by \code{\link{phs_internal_link}()} and \code{phs_page(id = )}).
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
