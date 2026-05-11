#' @keywords internal
#' @importFrom stats setNames
#' @importFrom utils URLencode object.size
"_PACKAGE"

#' PHS Shiny Development Toolkit
#'
#' @description
#' A comprehensive development toolkit to simplify and standardise Shiny
#' application development and delivery. This package works from the
#' foundations, providing PHS theming across reusable components to full app
#' templates, with compliance features, performance optimisation, and more.
#'
#' @keywords internal
#' @name phsshiny
NULL

# Set up resource paths when package loads
.onLoad <- function(libname, pkgname) {
  # Register www directory for serving static assets
  www_dir <- system.file("www", package = pkgname, mustWork = FALSE)
  if (www_dir != "") {
    shiny::addResourcePath("phsshiny", www_dir)
  }

  # Clear theme cache on package load (important for development workflow)
  # This ensures updated SCSS files are read when using devtools::load_all()
  phs_theme_env$parsed_scss <- NULL
  phs_theme_env$theme_cache <- NULL

  # Suppress bslib built-in contrast checks as not used within package
  if (is.null(getOption("bslib.color_contrast_warnings"))) {
    options(bslib.color_contrast_warnings = FALSE)
  }

  # Register state-file schemas
  register_builtin_state_schemas()

  invisible()
}
