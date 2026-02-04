#' Create a PHS-branded Bootstrap theme
#'
#' @description
#' Creates a Bootstrap theme using PHS design tokens. The theme ensures
#' consistent visual identity across PHS applications including
#' accessibility-compliant colour combinations. Design tokens are parsed
#' directly from SCSS, with YAML as a fall-back.
#'
#' @param preset Character string. Theme preset to use. Options:
#'   \itemize{
#'     \item \code{"phs"}: Standard PHS theme (default) with automatic dark mode support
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

  # Try to parse SCSS directly (source of truth)
  scss_file <- system.file("sass", "phs-brand.scss", package = "phsshiny")
  brand_tokens <- NULL

  if (scss_file != "" && file.exists(scss_file)) {
    tryCatch({
      scss_content <- readLines(scss_file)
      parsed <- parse_scss_variables(scss_content)

      # Extract colours from parsed SCSS
      color_palette <- parsed$color_palette
      semantic_colors <- parsed$semantic_colors

      # Resolve semantic colours to hex values
      # List contains variable names (e.g., "phs-purple", not "$phs-purple")
      all_vars <- parsed$variables

      primary_color_name <- semantic_colors$primary %||% "phs-purple"
      secondary_color_name <- semantic_colors$secondary %||% "phs-magenta"

      # Get hex values
      primary_hex <- resolve_color_to_hex(paste0("$", primary_color_name), all_vars)
      secondary_hex <- resolve_color_to_hex(paste0("$", secondary_color_name), all_vars)
      success_hex <- resolve_color_to_hex(paste0("$", semantic_colors$success %||% "phs-green"), all_vars)
      warning_hex <- resolve_color_to_hex(paste0("$", semantic_colors$warning %||% "phs-magenta"), all_vars)
      danger_hex <- resolve_color_to_hex(paste0("$", semantic_colors$danger %||% "phs-rust"), all_vars)
      info_hex <- resolve_color_to_hex(paste0("$", semantic_colors$info %||% "phs-teal"), all_vars)

      # Handle background colour - from semantic_colors or variables (SCSS source of truth)
      bg_value <- semantic_colors$background %||% all_vars$background %||% all_vars$bg
      if (grepl("^#[0-9a-fA-F]{3,6}$", bg_value)) {
        bg_hex <- toupper(bg_value)
      } else {
        bg_input <- paste0("$", gsub("^\\$", "", bg_value))
        bg_hex <- resolve_color_to_hex(bg_input, all_vars)
      }

      fg_value <- semantic_colors$foreground %||% all_vars$foreground %||% all_vars$fg
      if (grepl("^#[0-9a-fA-F]{3,6}$", fg_value)) {
        fg_hex <- toupper(fg_value)
      } else {
        fg_hex <- resolve_color_to_hex(paste0("$", gsub("^\\$", "", fg_value)), all_vars)
      }

      # Extract typography
      base_font <- parsed$typography$base$family %||% '"Source Sans 3", "Open Sans", sans-serif'
      heading_font <- parsed$typography$headings$family %||% base_font

      # Extract first font name from comma-separated font stack
      base_font_name <- trimws(strsplit(gsub('["\']', "", base_font), ",")[[1]][1])
      heading_font_name <- trimws(strsplit(gsub('["\']', "", heading_font), ",")[[1]][1])

      # Build theme arguments from SCSS
      theme_args <- list(
        bg = bg_hex,
        fg = fg_hex,
        primary = primary_hex,
        secondary = secondary_hex,
        success = success_hex,
        warning = warning_hex,
        danger = danger_hex,
        info = info_hex,
        base_font = bslib::font_google(base_font_name),
        heading_font = bslib::font_google(heading_font_name),
        ...
      )

      # Create theme
      theme <- do.call(bslib::bs_theme, theme_args)

      # Include all SCSS files in order (tokens first, then theme modes, then base)
      scss_files <- c(
        "phs-brand.scss",
        "phs-theme-modes.scss",
        "phs-base.scss"
      )

      scss_file_paths <- c()
      for (scss_file_name in scss_files) {
        scss_file_path <- system.file("sass",
                                      scss_file_name,
                                      package = "phsshiny")

        if (scss_file_path != "" && file.exists(scss_file_path)) {
          scss_file_paths <- c(scss_file_paths, scss_file_path)
        }
      }

      if (length(scss_file_paths) > 0) {
        scss_content <- lapply(scss_file_paths, readLines, warn = FALSE)
        combined_scss <- paste(unlist(scss_content), collapse = "\n")
        if (preset == "phs-dark") {
          combined_scss <- paste0(
            combined_scss, "\n\n",
            "html { color-scheme: dark; }\n",
            ":root { @include phs-dark-mode-colors; }\n"
          )
        }
        theme <- bslib::bs_add_rules(theme, combined_scss)
      }
      return(theme)
    }, error = function(e) {
      # If SCSS parsing fails, fall back to YAML
      warning("Failed to parse SCSS, falling back to YAML: ", conditionMessage(e))
    })
  }

  # Fallback to YAML if SCSS parsing failed or file not found
  if (is.null(brand)) {
    brand_file <- system.file("brand", "_brand.yml", package = "phsshiny")
    if (brand_file == "") {
      stop("Could not find default brand.yml file. Is the package installed?")
    }
    brand <- brand_file
  }

  # Load brand tokens from YAML
  brand_tokens <- yaml::read_yaml(brand)

  # Extract colour palette
  colors <- brand_tokens$color$palette

  # Set primary and secondary colours
  primary_color <- colors[[brand_tokens$color$primary %||% "phs-purple"]]
  secondary_color <- colors[[brand_tokens$color$secondary %||% "phs-magenta"]]

  # Extract typography (support both heading and headings for YAML consistency)
  base_font <- brand_tokens$typography$base$family
  heading_font <- brand_tokens$typography$heading$family %||%
    brand_tokens$typography$headings$family %||% base_font

  # Extract first font name from comma-separated font stack
  base_font_name <- trimws(strsplit(base_font, ",")[[1]][1])
  heading_font_name <- trimws(strsplit(heading_font, ",")[[1]][1])

  # Build theme arguments
  theme_args <- list(
    bg = colors[[brand_tokens$color$bg]],
    fg = colors[[brand_tokens$color$fg]],
    primary = primary_color,
    secondary = secondary_color,
    success = colors[[brand_tokens$color$success]],
    warning = colors[[brand_tokens$color$warning]],
    danger = colors[[brand_tokens$color$danger]],
    info = colors[[brand_tokens$color$info]],
    base_font = bslib::font_google(base_font_name),
    heading_font = bslib::font_google(heading_font_name),
    ...
  )

  # Create theme
  theme <- do.call(bslib::bs_theme, theme_args)

  # Include all SCSS files in order (same as SCSS path above)
  scss_files <- c(
    "phs-brand.scss",
    "phs-theme-modes.scss",
    "phs-base.scss"
  )

  scss_file_paths <- c()
  for (scss_file_name in scss_files) {
    scss_file_path <- system.file("sass", scss_file_name, package = "phsshiny")
    if (scss_file_path != "" && file.exists(scss_file_path)) {
      scss_file_paths <- c(scss_file_paths, scss_file_path)
    }
  }

  if (length(scss_file_paths) > 0) {
    scss_content <- lapply(scss_file_paths, readLines, warn = FALSE)
    combined_scss <- paste(unlist(scss_content), collapse = "\n")
    if (preset == "phs-dark") {
      combined_scss <- paste0(
        combined_scss, "\n\n",
        "html { color-scheme: dark; }\n",
        ":root { @include phs-dark-mode-colors; }\n"
      )
    }
    theme <- bslib::bs_add_rules(theme, combined_scss)
  }

  return(theme)
}
