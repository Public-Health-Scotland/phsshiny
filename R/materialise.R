#' Materialise the content descriptors
#'
#' @description
#' S3 generic and methods that convert content descriptor objects into Shiny
#' UI elements and server functions. This is the bridge between the
#' declarative content descriptors (Layer 2) and the rendered Shiny
#' application (Layer 4).
#'
#' Every method returns through \code{\link{materialised}()}, which defines
#' the shape:
#' \describe{
#'   \item{ui}{A Shiny UI element (htmltools tag, tagList, or bslib component).}
#'   \item{server}{A function with signature \code{function(input, output,
#'     session)}, or \code{NULL} if no server logic is needed.}
#'   \item{page_id, route}{Only for descriptors that become a navigable page.
#'     \code{\link{build_app_core}()} reads these to build the route registry.
#'     Absent for every other descriptor.}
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
#' @return A list with \code{$ui} and \code{$server}, plus \code{$page_id} and
#'   \code{$route} for page-like descriptors.
#'
#' @importFrom graphics plot.new text
#'
#' @name materialise
#' @keywords internal
NULL


#' Build a materialise result
#'
#' @description
#' The single constructor for what a \code{\link{materialise}()} method
#' returns. Most descriptors produce a \code{ui} and an optional
#' \code{server}. A descriptor that becomes a navigable page also carries its
#' \code{page_id} and \code{route}, which \code{\link{build_app_core}()} uses
#' to build the route registry for the client-side router.
#'
#' Going through this constructor means the contract is declared in one place
#' rather than inferred from what each method happens to return, and the two
#' page-only fields are visibly optional rather than a shape some callers know
#' about and others do not.
#'
#' @param ui A Shiny UI element.
#' @param server A \code{function(input, output, session)}, or \code{NULL}.
#' @param page_id Character or \code{NULL}. The id-safe page identifier, for
#'   page-like descriptors only.
#' @param route Character or \code{NULL}. The URL route for the page. Defaults
#'   to \code{page_id} when a \code{page_id} is given without one.
#' @param child_pages List or \code{NULL}. A topic returns its already
#'   materialised child pages here, because each child has to be wrapped in
#'   its own module using its own page id rather than the topic's.
#'
#' @return A list with \code{ui} and \code{server}, plus \code{page_id} and
#'   \code{route} when \code{page_id} is supplied, and \code{child_pages} for
#'   a topic.
#' @keywords internal
materialised <- function(ui, server = NULL, page_id = NULL, route = NULL,
                         child_pages = NULL) {
  result <- list(ui = ui, server = server)
  if (!is.null(page_id)) {
    result$page_id <- page_id
    result$route <- route %||% page_id
  }
  if (!is.null(child_pages)) {
    result$child_pages <- child_pages
  }
  result
}


#' @rdname materialise
#' @keywords internal
materialise <- function(x, ns = shiny::NS(NULL), context = list(), ...) {
  UseMethod("materialise")
}

#' @rdname materialise
#' @keywords internal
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
materialise.phs_custom <- function(x, ns = shiny::NS(NULL),
                                   context = list(), ...) {
  # UI can be a function taking ns, or a raw tag.
  ui <- if (is.function(x$ui)) x$ui(ns) else x$ui

  # phs_custom() lets an app producer write their own server code from
  # scratch, so unlike every other component type, nothing records which
  # page this one belongs to. Wrapping the user's server here is the
  # only chance to do that. Without it, phs_get_data() and
  # phs_get_switch_value() called inside the user's code would pick up
  # whichever page's built-in component happened to start most
  # recently, rather than this one.
  page_id <- context$page_id
  server <- if (is.null(x$server)) {
    NULL
  } else {
    user_server <- x$server
    function(input, output, session) {
      if (!is.null(session) && !is.null(page_id)) {
        session$userData[["phs_page_id"]] <- page_id
        session$userData[["phs_component_id"]] <- NULL
      }
      user_server(input, output, session)
    }
  }

  materialised(ui, server)
}
