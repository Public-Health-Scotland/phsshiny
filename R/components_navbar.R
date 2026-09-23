#' Internal PHS Navbar
#'
#' @description
#' Creates the standard PHS navbar brand element for use with
#' \code{bslib::page_navbar()}. Shows only the PHS logo (with dark mode
#' variant). Application title and subtitle are displayed in the publication
#' header below the navbar.
#'
#' This is an internal component used by app template builders, not called
#'   by app producers directly.
#'
#' @param theme_mode Logical. Whether the app includes theme mode switching.
#'   Default: \code{TRUE}.
#' @param logo_light Character. Light mode logo filename (in
#'   \code{inst/www/img/}). Default: \code{"phs-logo.svg"}.
#' @param logo_dark Character or \code{NULL}. Dark mode logo filename.
#'   Default: \code{"phs-logo-white.svg"}.
#'
#' @return An \code{htmltools::tags$div} element suitable for passing as
#'   the \code{title} argument of \code{bslib::page_navbar()}.
#'
#' @keywords internal
phs_navbar_internal <- function(theme_mode = TRUE,
                                logo_light = "phs-logo.svg",
                                logo_dark = "phs-logo-white.svg") {
  # Build theme-aware logo
  logo <- tryCatch(
    phs_theme_aware_img(
      asset_light = logo_light,
      asset_dark = logo_dark,
      alt = "Public Health Scotland",
      class = "phs-navbar-logo"
    ),
    error = function(e) {
      # Logo files may not exist yet; degrade gracefully
      NULL
    }
  )

  # Build navbar brand (logo only)
  htmltools::tags$div(
    class = "phs-navbar-brand",
    if (!is.null(logo)) {
      htmltools::tags$span(
        class = "phs-navbar-logo-wrapper",
        logo
      )
    }
  )
}

#' The navbar's Filters control
#'
#' @description
#' Opens the filter sidebar, or the drawer on a narrow screen.
#' \code{build_app_core()} places it as the last child of the navbar's
#' \code{.container-fluid}, after \code{.navbar-collapse} rather than inside
#' it, because the collapse is hidden until a narrow-screen reader opens the
#' menu. The script shows it only while the open page has filters, and points
#' it at that page's sidebar.
#'
#' The label says what the control will do rather than what it opens, so a
#' reader who sees the word and a reader who hears \code{aria-expanded} are
#' told the same thing. It starts closed, so it starts on "Show filters", and
#' phs-filter-sidebar.js changes both together from then on.
#'
#' @return A \code{<button>} tag.
#' @keywords internal
build_navbar_filters_control <- function() {
  htmltools::tags$button(
    type = "button",
    class = "nav-link phs-navbar-filters phs-hidden",
    `aria-expanded` = "false",
    `aria-label` = "Show filters",
    bsicons::bs_icon("funnel", a11y = "deco"),
    htmltools::tags$span(class = "phs-navbar-filters__label", "Show filters"),
    htmltools::tags$span(
      class = "phs-navbar-filters__count phs-hidden",
      `aria-hidden` = "true"
    )
  )
}

#' Navbar JavaScript Dependency
#'
#' @description
#' Provides mobile navbar enhancement JavaScript for click-to-close behaviour,
#' backdrop overlay management, and keyboard support.
#'
#' @return An HTML dependency object.
#'
#' @keywords internal
phs_navbar_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-navbar",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-navbar.js"
  )
}
