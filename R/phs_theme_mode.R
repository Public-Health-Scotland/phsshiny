#' Theme Mode Functions
#'
#' Functions for managing light, dark, and auto (device preference) mode.
#' Auto mode follows the device's prefers-color-scheme; Light and Dark force
#' an explicit theme.
#'
#' @section Minimal requirements:
#' Theme mode will be enabled by default in application templates with
#' (\code{theme_mode = TRUE}). No server code is required: the selector appears
#' in the 'More' dropdown, the user's choice is stored in the browser, and
#' standard images (navbar logo \code{phs-logo.svg}, footer OGL logo
#' \code{ogl-logo.svg}) switch to their \code{-white} variants in dark mode
#' automatically. To disable the selector, set \code{theme_mode = FALSE}.
#'
#' @keywords internal
#' @name theme-modes
NULL

#' htmlDependency for theme mode JS
#'
#' @return An \code{htmltools::htmlDependency} for the theme mode script.
#' @keywords internal
phs_theme_mode_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-theme-mode",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-theme-mode.js",
    all_files = FALSE
  )
}

#' Theme Mode Selector UI
#'
#' @description
#' Creates a segmented button control for selecting the display mode.
#' Supports three modes: Light, Dark, and Auto (follow device preference).
#' Usually used via \code{page_phs_dashboard()} with \code{theme_mode = TRUE};
#' no server code is required for theme switching or logo updates.
#'
#' This component is designed to be placed inside the 'More' dropdown
#' menu in PHS apps. It uses Bootstrap 5 button groups with radio
#' inputs for an accessible, keyboard-navigable toggle.
#'
#' @param id Character string. The input ID for the selector (used for \code{id}
#'   attributes; must be unique if multiple selectors exist). Default: "phs_theme_mode".
#' @param name Character string. The \code{name} attribute for the radio group.
#'   Use the same \code{name} for multiple selectors so they stay in sync.
#'   Default: same as \code{id}.
#'
#' @return A Shiny UI element containing the segmented control.
#'
#' @examples
#' \dontrun{
#' # The selector is automatically included in page_phs_dashboard()
#' # but can be used manually:
#' phs_theme_mode_selector("my_theme_mode")
#' }
#'
#' @export
phs_theme_mode_selector <- function(id = "phs_theme_mode", name = id) {
  selector <- htmltools::tags$div(
    class = "phs-theme-mode-selector",
    htmltools::tags$div(
      class = "btn-group",
      role = "group",
      `aria-label` = "Display mode selection",
      # Light button (checked state set by JS from localStorage/default)
      htmltools::tags$input(
        type = "radio",
        class = "btn-check",
        name = name,
        id = paste0(id, "-light"),
        value = "light",
        autocomplete = "off"
      ),
      htmltools::tags$label(
        class = "btn btn-outline-primary btn-sm",
        `for` = paste0(id, "-light"),
        bsicons::bs_icon("sun"),
        " Light"
      ),
      # Dark button
      htmltools::tags$input(
        type = "radio",
        class = "btn-check",
        name = name,
        id = paste0(id, "-dark"),
        value = "dark",
        autocomplete = "off"
      ),
      htmltools::tags$label(
        class = "btn btn-outline-primary btn-sm",
        `for` = paste0(id, "-dark"),
        bsicons::bs_icon("moon"),
        " Dark"
      ),
      # Auto button (follow device preference)
      htmltools::tags$input(
        type = "radio",
        class = "btn-check",
        name = name,
        id = paste0(id, "-auto"),
        value = "auto",
        autocomplete = "off"
      ),
      htmltools::tags$label(
        class = "btn btn-outline-primary btn-sm",
        `for` = paste0(id, "-auto"),
        bsicons::bs_icon("circle-half"),
        " Auto"
      )
    )
  )

  htmltools::attachDependencies(selector, phs_theme_mode_dependency())
}

#' Get Current Theme Mode
#'
#' @description
#' Retrieves the current theme mode from a Shiny session.
#' Returns "light" if no toggle is present or if the value cannot be determined.
#'
#' @param input The Shiny input object.
#' @param id Character string. The ID of the theme mode selector.
#'   Default: "phs_theme_mode".
#'
#' @return Character string: "light", "dark", or "auto".
#'
#' @examples
#' \dontrun{
#' server <- function(input, output, session) {
#'   observe({
#'     mode <- phs_get_theme_mode(input)
#'     message("Current theme mode: ", mode)
#'   })
#' }
#' }
#'
#' @export
phs_get_theme_mode <- function(input, id = "phs_theme_mode") {
  mode <- input[[id]]

  if (is.null(mode)) {
    return("light")
  }

  # Valid modes from the segmented control
  if (mode %in% c("light", "dark", "auto")) {
    return(mode)
  }

  return("light")
}
