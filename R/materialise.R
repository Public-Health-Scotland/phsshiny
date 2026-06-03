#' Materialise the content descriptors
#'
#' @description
#' S3 generic and methods that convert content descriptor objects into Shiny
#' UI elements and server functions. This is the bridge between the
#' declarative content descriptors (Layer 2) and the rendered Shiny
#' application (Layer 4).
#'
#' Each method returns a list with two elements:
#' \describe{
#'   \item{ui}{A Shiny UI element (htmltools tag, tagList, or bslib component).}
#'   \item{server}{A function with signature \code{function(input, output,
#'     session)}, or \code{NULL} if no server logic is needed.}
#' }
#'
#' @param x A content descriptor object inheriting from \code{"phs_content"}.
#' @param ns A Shiny namespace function (from \code{shiny::NS()}).
#'   Used for module-level ID isolation.
#' @param context Named list. Positional context for ID generation:
#'   \code{page_index}, \code{section_index}, \code{item_index},
#'   \code{config}.
#' @param ... Additional arguments passed to methods.
#'
#' @return A list with \code{$ui} and \code{$server} elements.
#'
#' @importFrom graphics plot.new text
#'
#' @name materialise
#' @keywords internal
NULL


#' @rdname materialise
#' @keywords internal
#' @export
materialise <- function(x, ns = shiny::NS(NULL), context = list(), ...) {
  UseMethod("materialise")
}

#' @rdname materialise
#' @keywords internal
#' @export
materialise.default <- function(x, ns = shiny::NS(NULL),
                                context = list(), ...) {
  stop(
    sprintf(
      paste0(
        "Cannot materialise object of class '%s'. ",
        "Expected a phs_content descriptor."
      ),
      paste(class(x), collapse = "/")
    ),
    call. = FALSE
  )
}

# ==============================================================================
# phs_custom -> escape hatch for developer-supplied UI / server
# ==============================================================================
#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_custom <- function(x, ns = shiny::NS(NULL),
                                   context = list(), ...) {
  # UI can be a function taking ns, or a raw tag.
  ui <- if (is.function(x$ui)) x$ui(ns) else x$ui

  list(ui = ui, server = x$server)
}


