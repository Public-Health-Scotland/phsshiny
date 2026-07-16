# Dev mode - a single switch that controls developer-facing diagnostics.
#
# Dev mode is off by default in deployed apps and on in interactive
# sessions. The framework uses it to gate noisy diagnostics that are
# useful while iterating but undesirable when deployed:
#
#   * SCSS-parsing fallback notices in phs_theme()
#   * State-file resolution hints in publication_state.R
#   * Future contrast / accessibility audits
#
# Resolution order (highest priority first):
#   1. options("phsshiny.dev_mode")        explicit override
#   2. Sys.getenv("PHSSHINY_DEV_MODE")     deployment override
#   3. interactive()                       sensible default
#
# Deploys must set `PHSSHINY_DEV_MODE=0` explicitly (the package
# does not infer from environment).


#' Is dev mode active? (in development)
#'
#' @description
#' Returns \code{TRUE} when phsshiny's developer-facing diagnostics
#' should fire. Resolution: explicit option wins, otherwise the
#' \code{PHSSHINY_DEV_MODE} environment variable (\code{"1"} / \code{"TRUE"}
#' / \code{"yes"} count as on, \code{"0"} / \code{"FALSE"} / \code{"no"} as
#' off), otherwise \code{interactive()}.
#'
#' @return Logical scalar.
#' @seealso \code{\link{phs_dev_mode_set}()}
#' @family dev
#' @keywords internal
phs_dev_mode <- function() {
  opt <- getOption("phsshiny.dev_mode", NULL)
  if (!is.null(opt)) {
    return(isTRUE(opt))
  }

  env <- Sys.getenv("PHSSHINY_DEV_MODE", unset = "")
  if (nzchar(env)) {
    return(tolower(env) %in% c("1", "true", "yes", "on"))
  }

  interactive()
}


#' Set dev mode for the current session (in development)
#'
#' @description
#' Sets \code{options(phsshiny.dev_mode = enabled)} so subsequent
#' calls to \code{phs_dev_mode()} return the requested state. Pass
#' \code{NULL} to clear the override and revert to environment-driven
#' resolution.
#'
#' @param enabled \code{TRUE}, \code{FALSE}, or \code{NULL} to clear.
#' @return Invisibly returns the previous option value.
#' @seealso \code{\link{phs_dev_mode}()}
#' @family dev
#' @keywords internal
phs_dev_mode_set <- function(enabled) {
  if (!is.null(enabled)) {
    stopifnot(is.logical(enabled), length(enabled) == 1L, !is.na(enabled))
  }
  old <- getOption("phsshiny.dev_mode", NULL)
  options(phsshiny.dev_mode = enabled)
  invisible(old)
}


#' Emit a developer-facing diagnostic message (in development)
#'
#' @description
#' Internal helper. Routes through \code{cli::cli_inform()} when dev
#' mode is active and is a silent no-op otherwise. Use this in
#' preference to \code{warning()} / \code{message()} for diagnostics
#' that are useful only while iterating on the framework.
#'
#' @param ... Arguments forwarded to \code{cli::cli_inform()}.
#' @param .frequency Forwarded to \code{cli::cli_inform()} (defaults
#'   to "regularly" - suppresses runaway repeat messages in
#'   reactive contexts).
#' @keywords internal
phs_dev_inform <- function(..., .frequency = "regularly") {
  if (!phs_dev_mode()) {
    return(invisible())
  }
  cli::cli_inform(..., .frequency = .frequency, .frequency_id = "phs_dev")
}
