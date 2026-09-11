# The data registry
#
# Declarations are collected by walking the page tree when the
# application is built, so a dataset is declared once where it is used
# and never listed a second time. Components hold the declaration object,
# so a component cannot name a dataset the application has not declared.

#' Collect every declaration the pages hold
#'
#' @description
#' Walks the page tree and gathers the \code{\link{phs_data}()} object
#' held by each component that shows data. Every container keeps its
#' contents under \code{children}, so one recursion reaches every leaf.
#' A component given a plain data frame or a function holds no
#' declaration and contributes nothing.
#'
#' @param pages A list of page or topic descriptors.
#' @return A named list of \code{phs_data} objects keyed by id, first
#'   occurrence first.
#' @keywords internal
collect_data_declarations <- function(pages) {
  found <- list()

  visit <- function(node) {
    if (is.null(node)) {
      return(invisible())
    }
    if (inherits(node, c("phs_kpi", "phs_table", "phs_chart", "phs_custom"))) {
      if (is_phs_data(node$data)) {
        found[[length(found) + 1L]] <<- node$data
      }
      return(invisible())
    }
    for (child in node$children %||% list()) visit(child)
    invisible()
  }

  for (page in pages) visit(page)

  validate_data_layer_ids(found)

  if (length(found) == 0L) {
    return(list())
  }

  ids <- vapply(found, function(d) d$id, character(1))
  first <- !duplicated(ids)
  stats::setNames(found[first], ids[first])
}
