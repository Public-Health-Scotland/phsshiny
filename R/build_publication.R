#' Build a Publication App
#'
#' @description
#' Internal builder that assembles a complete publication app from content
#' descriptors. Delegates to \code{build_app_core()}.
#'
#' This function exists as an extension point for publication-specific
#' logic (e.g., pre-processing metadata, adding publication-only defaults).
#' Currently a thin pass-through to \code{build_app_core()}.
#'
#' @param title Character. Application title.
#' @param subtitle Character or \code{NULL}.
#' @param home_page A \code{phs_page} descriptor for the landing page,
#'   or \code{NULL}.
#' @param pages List of \code{phs_page} or \code{phs_topic} descriptors.
#' @param metadata Named list. Application metadata.
#' @param config List. Merged configuration, as returned by
#'   \code{phs_config()}. \code{NULL} uses the configuration currently in
#'   force, which is the defaults when the app has not loaded its own.
#' @param theme_mode Logical. Include theme mode toggle.
#' @param ... Additional arguments (currently unused).
#'
#' @return A \code{shiny::shinyApp} object.
#'
#' @keywords internal
build_publication_app <- function(title, subtitle = NULL,
                                  home_page = NULL,
                                  pages = list(),
                                  global_controls = NULL,
                                  metadata = list(),
                                  config = NULL,
                                  theme_mode = TRUE,
                                  banner = NULL, ...) {
  config <- config %||% current_config()

  build_app_core(
    title = title, subtitle = subtitle,
    home_page = home_page, pages = pages,
    global_controls = global_controls,
    metadata = metadata, config = config,
    theme_mode = theme_mode, banner = banner,
    app_type = "publication",
    ...
  )
}
