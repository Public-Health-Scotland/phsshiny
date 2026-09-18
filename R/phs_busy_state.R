#' Busy-state dependency
#'
#' @description
#' Attaches the script that marks a card \code{aria-busy} while one of its
#' outputs recomputes, so assistive technology hears what the fade in the
#' stylesheet shows. \code{build_app_core()} attaches it once per
#' application.
#'
#' @return An \code{htmltools::htmlDependency}.
#' @keywords internal
phs_busy_state_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-busy-state",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-busy-state.js",
    all_files = FALSE
  )
}
