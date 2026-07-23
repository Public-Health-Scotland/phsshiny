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
#' @section Extending the package:
#' \code{\link{phs_custom}()} is the supported way to add UI or server logic
#' the descriptors do not cover. The \code{materialise()} function converts
#' descriptors into Shiny output and is internal by design, this is so that
#' the rendering layer can be updated and make changes without breaking apps.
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

  # bslib::color_contrast_warnings can fire for Bootstrap utility classes
  # that PHS apps don't actually use. The Bootstrap base palette is
  # aliased onto PHS tokens in `inst/sass/phs-base.scss` so any class an
  # app does use already meets AAA contrast. The suppression below
  # stays out of the way of explicit opt-ins by the
  # app producer (set `options(bslib.color_contrast_warnings = TRUE)` to
  # re-enable while developing custom utility-class combinations).
  if (is.null(getOption("bslib.color_contrast_warnings"))) {
    options(bslib.color_contrast_warnings = FALSE)
  }

  # Register state-file schemas
  register_builtin_state_schemas()

  invisible()
}
