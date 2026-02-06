#' @keywords internal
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
}
