#' Theme Mode Functions
#'
#' Functions for managing light, dark, and auto (device preference) mode.
#' Auto mode follows the device's prefers-color-scheme, while Light and Dark
#' force an explicit theme.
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

#' Theme mode selector UI
#'
#' @description
#' Creates a segmented button control for selecting the display mode.
#' Supports three modes: Light, Dark, and Auto (follow device preference).
#' Usually used via \code{page_phs_dashboard()} with \code{theme_mode = TRUE},
#' so no server code is required for theme switching or logo updates.
#'
#' This component is designed to be placed inside the 'More' dropdown
#' menu in PHS apps. It uses Bootstrap 5 button groups with radio
#' inputs for an accessible, keyboard-navigable toggle.
#'
#' @param id Character string. Base ID for the selector. Used to derive the
#'   options-panel ID (\code{phs-theme-options-<id>}) referenced by
#'   \code{aria-controls} on the toggle button. Default: "phs_theme_mode".
#' @param name Character string. Kept for API compatibility, not used
#'   internally. Default: same as \code{id}.
#'
#' @return A Shiny UI element containing the theme mode buttons.
#'
#' @examples
#' \dontrun{
#' # The selector is automatically included in page_phs_dashboard()
#' # but can be used manually:
#' phs_theme_mode_selector("my_theme_mode")
#' }
#'
#' @family theme
#' @keywords internal
phs_theme_mode_selector <- function(id = "phs_theme_mode", name = id) {
  options_id <- paste0("phs-theme-options-", id)

  selector <- htmltools::tags$div(
    class = "phs-theme-mode-selector",
    # Toggle button - shows icon + "Theme" heading + current mode label.
    # tabindex="-1" matches bslib dropdown items (arrow-key navigation only).
    # aria-expanded / aria-controls are managed by phs-theme-mode.js.
    # e.stopPropagation() in JS keeps the More dropdown open when toggled.
    htmltools::tags$button(
      type = "button",
      class = "dropdown-item d-flex align-items-center justify-content-between",
      tabindex = "-1",
      # aria-label overrides the computed name from text content (which would be
      # "circle half Theme Light" - concatenating icon title + text children).
      # JS updates this via syncThemeCurrentLabel() on every mode change.
      `aria-label` = "Theme mode selection control, currently Light",
      `aria-haspopup` = "menu",
      `aria-expanded` = "false",
      `aria-controls` = options_id,
      `data-phs-theme-toggle` = id,
      htmltools::tags$span(
        class = "d-flex align-items-center gap-2",
        bsicons::bs_icon("circle-half"), "Theme"
      ),
      htmltools::tags$span(
        class = "d-flex align-items-center gap-2",
        htmltools::tags$span(
          class = "phs-theme-current-label text-muted",
          "Light",  # Default; JS updates to stored mode on init and on every change
        ),
        bsicons::bs_icon("caret-down-fill", class = "phs-theme-caret")
      )
    ),
    # Options panel - hidden by default (d-none); revealed when toggle is clicked.
    # role="group" + aria-label provides a single "Select theme" announcement.
    # tabindex="-1" on each button matches bslib items; Bootstrap's arrow-key
    # handler finds them via .dropdown-item once d-none is removed.
    htmltools::tags$div(
      id = options_id,
      class = "phs-theme-options d-none",
      role = "menu",
      `aria-label` = "Select theme",
      # Light
      htmltools::tags$button(
        type = "button",
        class = "dropdown-item ps-4",
        role = "menuitemradio",
        tabindex = "-1",
        `aria-checked` = "false",
        `data-phs-theme-value` = "light",
        bsicons::bs_icon("sun"), " Light"
      ),
      # Dark
      htmltools::tags$button(
        type = "button",
        class = "dropdown-item ps-4",
        role = "menuitemradio",
        tabindex = "-1",
        `aria-checked` = "false",
        `data-phs-theme-value` = "dark",
        bsicons::bs_icon("moon"), " Dark"
      ),
      # Auto (follow device colour-scheme preference)
      htmltools::tags$button(
        type = "button",
        class = "dropdown-item ps-4",
        role = "menuitemradio",
        tabindex = "-1",
        `aria-checked` = "false",
        `data-phs-theme-value` = "auto",
        bsicons::bs_icon("circle-half"), " Auto"
      )
    )
  )

  htmltools::attachDependencies(selector, phs_theme_mode_dependency())
}

#' Get the current theme mode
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
#' @family theme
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
