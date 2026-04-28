#' @keywords internal
phs_control_panel_dependency <- function() {
  htmltools::tagList(
    htmltools::htmlDependency(
      name       = "phs-select-input",
      version    = utils::packageVersion("phsshiny"),
      package    = "phsshiny",
      src        = "www/js",
      script     = "phs-select-input.js",
      all_files  = FALSE
    ),
    htmltools::htmlDependency(
      name    = "phs-control-panel",
      version = utils::packageVersion("phsshiny"),
      package = "phsshiny",
      src     = "www/js",
      script  = "phs-control-panel.js"
    )
  )
}
