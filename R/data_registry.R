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

#' Does any page in the application render a filter sidebar?
#'
#' @description
#' Walks the page tree, following the same route into a topic's children as
#' \code{\link{collect_data_declarations}()} does into a component's, and
#' decides for each \code{phs_page} / \code{phs_dashboard} whether it would
#' end up with a filter sidebar. This mirrors the smart-default rule
#' \code{resolve_page_controls()} (\code{R/materialise_layout.R}) applies at
#' materialise time: an explicit \code{phs_control_panel} always renders
#' one, a page left at the default renders one only when the app declares
#' \code{global_controls}, and a page that opts out with
#' \code{controls = FALSE} never does. \code{build_app_core()} uses the
#' answer to decide whether the navbar carries a Filters control at all -
#' one walk answers it for every page rather than each page deciding for
#' itself after the fact.
#'
#' @param pages A list of page or topic descriptors.
#' @param global_controls The app's \code{global_controls} argument, or
#'   \code{NULL}.
#' @return \code{TRUE} if at least one page would render a sidebar.
#' @keywords internal
app_has_filters <- function(pages, global_controls) {
  globals_declared <- !is.null(global_controls) && length(global_controls) > 0

  page_would_show_sidebar <- function(node) {
    if (inherits(node$controls, "phs_control_panel")) {
      return(TRUE)
    }
    is.null(node$controls) && globals_declared
  }

  visit <- function(node) {
    if (is.null(node)) {
      return(FALSE)
    }
    if (inherits(node, c("phs_page", "phs_dashboard"))) {
      return(page_would_show_sidebar(node))
    }
    if (inherits(node, "phs_topic")) {
      for (child in node$children %||% list()) {
        if (visit(child)) {
          return(TRUE)
        }
      }
    }
    FALSE
  }

  for (page in pages) {
    if (visit(page)) {
      return(TRUE)
    }
  }
  FALSE
}

#' Count what an application's pages are made of
#'
#' @description
#' Walks the page tree once and counts the data components it holds, how
#' many hold a declaration rather than a bare frame or function, and how
#' many are custom components the framework cannot describe. The gate
#' reports these so an application's position in the data layer is a
#' readout rather than something to work out by hand.
#'
#' The walk follows the same rule as
#' \code{\link{collect_data_declarations}()}, so the two agree about
#' which nodes are leaves and neither can count something the other
#' cannot see.
#'
#' @param pages A list of page descriptors.
#' @param registry The registry \code{\link{collect_data_declarations}()}
#'   returned for the same pages.
#' @return A named list of counts, including \code{downloads}, the tables
#'   and charts that offer the download dialog.
#' @keywords internal
summarise_app_data <- function(pages, registry) {
  # An environment rather than a list, because the walk is recursive and
  # each visit has to add to counts the caller can still read afterwards.
  counts <- new.env(parent = emptyenv())
  counts$data_components <- 0L
  counts$declared <- 0L
  counts$undeclared <- 0L
  counts$custom <- 0L
  counts$downloads <- 0L

  visit <- function(node) {
    if (is.null(node)) {
      return(invisible())
    }
    if (inherits(node, "phs_custom")) {
      counts$custom <- counts$custom + 1L
      return(invisible())
    }
    if (inherits(node, c("phs_kpi", "phs_table", "phs_chart"))) {
      if (!is.null(node$data)) {
        counts$data_components <- counts$data_components + 1L
        if (is_phs_data(node$data)) {
          counts$declared <- counts$declared + 1L
        } else {
          counts$undeclared <- counts$undeclared + 1L
        }
      }
      if (inherits(node, c("phs_table", "phs_chart")) && isTRUE(node$download)) {
        counts$downloads <- counts$downloads + 1L
      }
      return(invisible())
    }
    for (child in node$children %||% list()) visit(child)
    invisible()
  }

  for (page in pages) visit(page)

  list(
    pages = length(pages),
    data_components = counts$data_components,
    declared = counts$declared,
    undeclared = counts$undeclared,
    custom = counts$custom,
    downloads = counts$downloads,
    datasets = length(registry),
    with_contract = sum(vapply(registry, function(d) {
      # A contract that cannot be read is not a contract for counting
      # purposes. Saying so is phs_check_app()'s job, and it cannot do it
      # if counting stopped the build first.
      !is.null(tryCatch(contract_object(d), error = function(e) NULL))
    }, logical(1)))
  )
}
