#' Create a PHS-branded Bootstrap theme
#'
#' @description
#' Creates a Bootstrap theme using PHS design tokens. The theme ensures
#' consistent visual identity across PHS applications including
#' accessibility-compliant colour combinations. Design tokens are parsed
#' directly from SCSS, with YAML available as a fall-back.
#'
#' @param preset Character string. Theme preset to use. Options:
#'   \itemize{
#'     \item \code{"phs"}: Standard PHS theme (default) with automatic dark
#'       mode support
#'     \item \code{"phs-dark"}: Force dark mode variant
#'   }
#' @param brand Character string or NULL. Path to custom brand.yml file.
#'   If NULL, uses the default PHS brand file from the package.
#' @param ... Additional arguments passed to \code{\link[bslib]{bs_theme}()}.
#'
#' @details
#' The theme parses design tokens directly from \code{inst/sass/phs-brand.scss}.
#' If SCSS parsing fails, it falls back to \code{inst/brand/_brand.yml}.
#' All colour combinations meet WCAG 2.1 AA+ contrast requirements.
#'
#' @return A \code{bslib::bs_theme} object.
#'
#' @examples
#' \dontrun{
#' # Use default PHS theme
#' theme <- phs_theme()
#'
#' # Use with Shiny app
#' ui <- fluidPage(
#'   theme = phs_theme(),
#'   h1("My PHS Dashboard")
#' )
#' }
#'
#' @seealso \code{\link[bslib]{bs_theme}()}
#'
#' @importFrom rlang %||%
#' @importFrom sass sass_file
#' @importFrom bslib bs_add_rules
#' @family theme
#' @export
phs_theme <- function(
  preset = "phs",
  brand = NULL,
  ...
) {
  # Validate preset
  valid_presets <- c("phs", "phs-dark")
  if (!preset %in% valid_presets) {
    stop(
      "Invalid preset. Must be one of: ",
      paste(valid_presets, collapse = ", ")
    )
  }

  # Check theme cache - keyed by (preset, brand)
  # Additional ... args are rare and not cached (force rebuild)
  extra_args <- list(...)
  cache_key <- paste0(preset, "|", brand %||% "default")
  use_cache <- length(extra_args) == 0

  if (use_cache) {
    cached <- phs_theme_env$theme_cache[[cache_key]]
    if (!is.null(cached)) {
      return(cached)
    }
  }

  theme <- NULL

  # SCSS path (primary)
  scss_file <- system.file("sass", "phs-brand.scss", package = "phsshiny")

  if (scss_file != "" && file.exists(scss_file)) {
    theme <- tryCatch(
      {
        # Use cached parse result if available
        if (is.null(phs_theme_env$parsed_scss)) {
          phs_theme_env$parsed_scss <- parse_scss_variables(readLines(scss_file))
        }
        tokens <- extract_theme_tokens(phs_theme_env$parsed_scss)
        build_phs_theme(tokens, preset = preset, ...)
      },
      error = function(e) {
        # Fallback is the documented behaviour, only surface a
        # diagnostic when the developer has dev mode on so deployed
        # apps stay quiet.
        phs_dev_inform(c(
          "SCSS parsing failed; falling back to bundled YAML tokens.",
          "i" = "{conditionMessage(e)}"
        ))
        NULL
      }
    )
  }

  # YAML path (fallback)
  if (is.null(theme)) {
    if (is.null(brand)) {
      brand_file <- system.file("brand", "_brand.yml", package = "phsshiny")
      if (brand_file == "") {
        stop("Could not find default brand.yml file. Is the package installed?")
      }
      brand <- brand_file
    }

    brand_data <- yaml::read_yaml(brand)
    tokens <- extract_theme_tokens_from_yaml(brand_data)
    theme <- build_phs_theme(tokens, preset = preset, ...)
  }

  # Cache the built theme
  if (use_cache) {
    if (is.null(phs_theme_env$theme_cache)) {
      phs_theme_env$theme_cache <- list()
    }
    phs_theme_env$theme_cache[[cache_key]] <- theme
  }

  theme
}
