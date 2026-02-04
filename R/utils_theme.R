#' Generate brand YAML from SCSS source file
#'
#' @description
#' Parses SCSS variables from \code{inst/css/phs-brand.scss} and generates
#' a \code{_brand.yml} file. This makes SCSS the single source of truth while
#' maintaining YAML for cross-language compatibility and documentation.
#'
#' @param scss_path Character string. Path to SCSS file. If NULL, uses the
#'   default package SCSS file.
#' @param output_path Character string. Path where YAML file should be written.
#'   If NULL, writes to the default location (\code{inst/brand/_brand.yml}
#'   during development, or returns YAML as string if package is installed).
#'   Use \code{output_path = FALSE} to return the YAML as a string.
#' @param meta List. Metadata to include in YAML (name, version, links, etc.).
#'   If NULL, uses default PHS metadata.
#'
#' @return If \code{output_path = FALSE}, returns YAML as a character string.
#'   Otherwise, writes to file and returns the string invisibly.
#'
#' @details
#' This function extracts:
#' \itemize{
#'   \item Colour palette (all \code{$phs-*} and \code{$grey-*} variables)
#'   \item Semantic colour mappings (primary, secondary, success, etc.)
#'   \item Spacing scale and base unit
#'   \item Typography settings (fonts, sizes, line heights)
#'   \item Layout constraints (max-width, breakpoints)
#' }
#'
#' Variable references are resolved (e.g., \code{$primary: $phs-purple} becomes
#' \code{primary: phs-purple} in YAML).
#'
#' The function automatically detects whether it's running during package
#' development (using the \code{inst/} directory) or from an installed package.
#'
#' @examples
#' \dontrun{
#' # Generate YAML from SCSS (writes to default location)
#' generate_brand_yaml()
#'
#' # Generate to specific location
#' generate_brand_yaml(output_path = "custom-brand.yml")
#'
#' # Get YAML as string without writing to file
#' yaml_content <- generate_brand_yaml(output_path = FALSE)
#' }
#'
#' @export
generate_brand_yaml <- function(
  scss_path = NULL,
  output_path = NULL,
  meta = NULL
) {
  # Find package root (works during development and when installed)
  pkg_paths <- find_package_paths()

  # Get SCSS file path (use brand file as source of truth)
  if (is.null(scss_path)) {
    # Try brand file first (source of truth for design tokens)
    brand_path <- system.file("sass", "phs-brand.scss", package = "phsshiny")
    if (brand_path != "" && file.exists(brand_path)) {
      scss_path <- brand_path
    } else {
      # Fallback to main stylesheet (for backward compatibility)
      main_path <- system.file("sass", "phsshiny.scss", package = "phsshiny")
      if (main_path != "" && file.exists(main_path)) {
        scss_path <- main_path
      } else {
        scss_path <- pkg_paths$scss
        if (is.null(scss_path) || !file.exists(scss_path)) {
          stop(
            "Could not find SCSS file. ",
            "Ensure you're in the correct directory or the package is installed."
          )
        }
      }
    }
  }

  if (!file.exists(scss_path)) {
    stop("SCSS file not found: ", scss_path)
  }

  # Determine output path
  write_to_file <- TRUE
  if (isFALSE(output_path)) {
    write_to_file <- FALSE
  } else if (is.null(output_path)) {
    # Use default location
    output_path <- pkg_paths$yaml
    if (is.null(output_path)) {
      # Can't determine default path, return string
      write_to_file <- FALSE
      message("Could not determine default output path. Returning YAML as string.")
    }
  }

  # Read SCSS file
  scss_content <- readLines(scss_path, warn = FALSE)

  # Parse SCSS variables
  parsed <- parse_scss_variables(scss_content)

  # Build YAML structure
  yaml_data <- build_yaml_structure(parsed, meta)

  # Convert to YAML string
  # Use write_yaml then read back for consistent formatting
  temp_file <- tempfile(fileext = ".yml")
  yaml::write_yaml(yaml_data, temp_file, indent = 2)
  yaml_string <- paste(readLines(temp_file, warn = FALSE), collapse = "\n")
  unlink(temp_file)

  # Write to file or return string
  if (!write_to_file) {
    return(yaml_string)
  } else {
    # Ensure directory exists
    output_dir <- dirname(output_path)
    if (!dir.exists(output_dir)) {
      dir.create(output_dir, recursive = TRUE)
    }
    writeLines(yaml_string, output_path)
    message("Brand YAML generated: ", output_path)
    return(invisible(yaml_string))
  }
}

#' Find package file paths
#'
#' @description
#' Locates the SCSS and YAML file paths, working both during package development
#' and when the package is installed.
#'
#' @return List with \code{scss} and \code{yaml} paths, or NULL if not found.
#'
#' @keywords internal
find_package_paths <- function() {
  scss_path <- NULL
  yaml_path <- NULL

  # Try 1: Check if we're in a development environment (inst directory exists)
  # Look for common package root indicators
  possible_roots <- c(
    getwd(),
    dirname(getwd()),
    Sys.getenv("R_PACKAGE_DIR", unset = NA)
  )

  for (root in possible_roots) {
    if (is.na(root) || root == "") next

    # Try tokens file first (source of truth)
    inst_scss <- file.path(root, "inst", "sass", "phs-brand.scss")
    inst_yaml <- file.path(root, "inst", "brand", "_brand.yml")

    if (file.exists(inst_scss)) {
      scss_path <- inst_scss
      yaml_path <- inst_yaml
      break
    }
  }

  # Try 2: Use system.file() for installed package
  if (is.null(scss_path)) {
    # Try tokens file first
    installed_scss <- system.file("sass", "phs-brand.scss", package = "phsshiny")
    if (installed_scss != "") {
      scss_path <- installed_scss
      # When installed, YAML is read-only, so we can't write to it
      # Return NULL for yaml_path to trigger string return
      yaml_path <- NULL
    }
  }

  list(scss = scss_path, yaml = yaml_path)
}

#' Parse SCSS variables from file content
#'
#' @param scss_content Character vector. Lines of SCSS file.
#'
#' @return List with parsed variables.
#'
#' @keywords internal
parse_scss_variables <- function(scss_content) {
  # Remove comments and empty lines
  scss_content <- gsub("//.*$", "", scss_content)  # single-line comments
  scss_content <- scss_content[!grepl("^\\s*$", scss_content)]  # empty lines

  # Storage for variables
  variables <- list()
  color_palette <- list()
  semantic_colors <- list()
  spacing <- list()
  typography <- list()
  layout <- list()

  # Parse variable declarations: $name: value;
  var_pattern <- "^\\s*\\$([a-zA-Z0-9_-]+)\\s*:\\s*(.+?)\\s*;"
  var_matches <- regmatches(scss_content, regexec(var_pattern, scss_content))

  for (match in var_matches) {
    if (length(match) == 3) {
      var_name <- match[2]
      var_value <- trimws(match[3])

      # Remove quotes if present
      var_value <- gsub('^["\']|["\']$', "", var_value)

      # Store variable
      variables[[var_name]] <- var_value

      # Categorise variables
      if (grepl("^phs-font|^phs-line-height|^font-family", var_name)) {
        # Typography variables (check BEFORE generic phs-* pattern)
        if (var_name == "phs-font-family-base") {
          typography$base$family <- var_value
        } else if (var_name == "phs-font-size-base") {
          typography$base$size <- var_value
        } else if (var_name == "phs-line-height-base") {
          typography$base$`line-height` <- var_value
        } else if (var_name == "font-family-heading") {
          typography$headings$family <- var_value
        } else if (var_name == "font-family-monospace") {
          typography$monospace$family <- var_value
        } else if (var_name == "font-family-link-color") {
          # This is a colour reference, handled separately
        }
      } else if (grepl("^phs-max-width|^phs-content-padding", var_name)) {
        # Layout variables (check BEFORE generic phs-* pattern)
        if (var_name == "phs-max-width") {
          layout$`max-width` <- var_value
        } else if (var_name == "phs-content-padding") {
          layout$`content-padding` <- var_value
        }
      } else if (grepl("^phs-spacing", var_name)) {
        # Spacing variables (check BEFORE generic phs-* pattern)
        if (var_name == "phs-spacing-base") {
          spacing$base <- var_value
        }
      } else if (grepl("^phs-|^grey-", var_name)) {
        # Colour palette (generic phs-* pattern - check LAST among phs-* patterns)
        if (grepl("^#[0-9a-fA-F]{6}$", var_value) || grepl("^#[0-9a-fA-F]{3}$", var_value)) {
          color_palette[[var_name]] <- toupper(var_value)
        }
      } else if (var_name %in% c("primary", "secondary", "tertiary", "success", "warning", "danger", "info", "background", "foreground")) {
        # Semantic colour mappings
        semantic_colors[[var_name]] <- var_value
      }
    }
  }

  # Parse spacing scale map
  spacing_scale <- parse_spacing_scale(scss_content)

  # Resolve semantic colour references
  semantic_colors <- resolve_color_references(semantic_colors, variables)

  return(list(
    variables = variables,
    color_palette = color_palette,
    semantic_colors = semantic_colors,
    spacing = c(spacing, list(scale = spacing_scale)),
    typography = typography,
    layout = layout
  ))
}

#' Parse spacing scale from SCSS map
#'
#' @param scss_content Character vector. Lines of SCSS file.
#'
#' @return Numeric vector of spacing values.
#'
#' @keywords internal
parse_spacing_scale <- function(scss_content) {
  # Find spacing scale map
  scale_start <- grep("\\$phs-spacing-scale\\s*\\(", scss_content)
  if (length(scale_start) == 0) {
    return(c(4, 8, 12, 16, 24, 32, 48, 64))  # Default
  }

  # Extract map content
  scale_lines <- c()
  brace_count <- 0
  started <- FALSE

  for (i in scale_start:length(scss_content)) {
    line <- scss_content[i]
    if (grepl("\\$phs-spacing-scale", line)) {
      started <- TRUE
    }
    if (started) {
      scale_lines <- c(scale_lines, line)
      brace_count <- brace_count + nchar(gsub("[^{]", "", line)) - nchar(gsub("[^}]", "", line))
      if (brace_count <= 0 && grepl("}", line)) {
        break
      }
    }
  }

  # Extract numeric values from comments or calculations
  # Look for patterns like: // 4px, // 8px, etc.
  scale_values <- c()
  for (line in scale_lines) {
    comment_match <- regmatches(line, regexec("//\\s*(\\d+)px", line))
    if (length(comment_match[[1]]) > 1) {
      scale_values <- c(scale_values, as.numeric(comment_match[[1]][2]))
    }
  }

  if (length(scale_values) > 0) {
    return(scale_values)
  }

  # Fallback: extract from multiplier pattern
  multipliers <- c(1, 2, 3, 4, 6, 8, 12, 16)

  return(multipliers * 4)  # Assuming 4px base
}

#' Resolve colour variable references
#'
#' @param semantic_colors List. Semantic colour mappings.
#' @param variables List. All parsed variables.
#'
#' @return List with resolved colour references.
#'
#' @keywords internal
resolve_color_references <- function(semantic_colors, variables) {
  resolved <- list()

  for (name in names(semantic_colors)) {
    value <- semantic_colors[[name]]
    # If value starts with $, it's a reference
    if (grepl("^\\$", value)) {
      ref_name <- gsub("^\\$", "", value)
      # Resolve reference (remove $ prefix from variable name)
      if (ref_name %in% names(variables)) {
        # Check if it's a colour palette variable
        if (grepl("^phs-", ref_name) || grepl("^grey-", ref_name)) {
          resolved[[name]] <- ref_name
        } else {
          # Follow the chain
          ref_value <- variables[[ref_name]]
          if (grepl("^\\$", ref_value)) {
            ref_name2 <- gsub("^\\$", "", ref_value)
            resolved[[name]] <- ref_name2
          } else {
            resolved[[name]] <- ref_value
          }
        }
      } else {
        resolved[[name]] <- value
      }
    } else {
      resolved[[name]] <- value
    }
  }

  return(resolved)
}

#' Resolve SCSS colour reference to hex value
#'
#' @param color_ref Character string. Colour reference (e.g., "$phs-purple" or
#'   variable name).
#' @param variables List. All parsed SCSS variables.
#'
#' @return Character string. Hex colour value or original value if not
#'   resolvable.
#'
#' @keywords internal
resolve_color_to_hex <- function(color_ref, variables) {
  # Remove $ prefix if present
  var_name <- gsub("^\\$", "", color_ref)

  # If it's already a hex value, return it
  if (grepl("^#[0-9a-fA-F]{3,6}$", color_ref)) {
    return(toupper(color_ref))
  }

  # If it's a variable reference, resolve it
  if (var_name %in% names(variables)) {
    value <- variables[[var_name]]
    # Recursively resolve if it's another reference
    if (grepl("^\\$", value)) {
      return(resolve_color_to_hex(value, variables))
    }
    # If it's a hex value, return it
    if (grepl("^#[0-9a-fA-F]{3,6}$", value)) {
      return(toupper(value))
    }
    # Otherwise, try to resolve as another variable
    return(resolve_color_to_hex(value, variables))
  }

  # If we can't resolve it, return the original
  return(color_ref)
}

#' Build YAML structure from parsed SCSS
#'
#' @param parsed List. Parsed SCSS variables.
#' @param meta List. Metadata to include.
#'
#' @return List. YAML structure.
#'
#' @keywords internal
build_yaml_structure <- function(parsed, meta = NULL) {
  # Default metadata
  if (is.null(meta)) {
    meta <- list(
      name = list(
        full = "Public Health Scotland",
        short = "PHS"
      ),
      link = list(
        website = "https://www.publichealthscotland.scot",
        github = "https://github.com/Public-Health-Scotland"
      ),
      version = "0.0.0.9000"
    )
  }

  # Build colour structure
  color_structure <- list(
    palette = parsed$color_palette
  )

  # Add semantic mappings
  for (name in names(parsed$semantic_colors)) {
    color_structure[[name]] <- parsed$semantic_colors[[name]]
  }

  # Add semantic colour name mappings (purple, magenta, etc.)
  # These are added as separate entries, not as a comment
  semantic_name_mappings <- list()
  for (name in names(parsed$color_palette)) {
    if (grepl("^phs-", name)) {
      short_name <- gsub("^phs-", "", name)
      if (!short_name %in% c("dark-grey", "liberty")) {  # Skip some mappings
        semantic_name_mappings[[short_name]] <- name
      }
    }
  }

  # Add semantic name mappings to colour structure
  for (name in names(semantic_name_mappings)) {
    color_structure[[name]] <- semantic_name_mappings[[name]]
  }

  # Add Bootstrap mappings
  if ("background" %in% names(parsed$semantic_colors)) {
    color_structure$bg <- "background"
    color_structure$fg <- "foreground"
  }

  # Build typography structure
  typography_structure <- list()

  # Extract fonts from base family
  if (!is.null(parsed$typography$base$family)) {
    font_families <- extract_font_families(parsed$typography$base$family)
    typography_structure$fonts <- font_families
  }

  # Add typography settings
  if (!is.null(parsed$typography$base)) {
    typography_structure$base <- parsed$typography$base
  }
  if (!is.null(parsed$typography$headings)) {
    typography_structure$headings <- parsed$typography$headings
  }
  if (!is.null(parsed$typography$monospace)) {
    typography_structure$monospace <- parsed$typography$monospace
  }

  # Add link colour if available
  if (!is.null(parsed$variables$`font-family-link-color`)) {
    link_color_ref <- gsub("^\\$", "", parsed$variables$`font-family-link-color`)
    typography_structure$link <- list(
      family = parsed$typography$base$family %||% parsed$typography$headings$family,
      color = link_color_ref
    )
  }

  # Build final YAML structure
  yaml_structure <- list(
    meta = meta,
    color = color_structure,
    typography = typography_structure,
    spacing = parsed$spacing,
    layout = parsed$layout
  )

  return(yaml_structure)
}

#' Extract font family information from font stack string
#'
#' @param font_stack Character string. Font family stack.
#'
#' @return List of font definitions.
#'
#' @keywords internal
extract_font_families <- function(font_stack) {
  # Remove quotes and split by comma
  font_stack <- gsub('["\']', "", font_stack)
  font_names <- trimws(strsplit(font_stack, ",")[[1]])

  fonts <- list()
  for (font_name in font_names) {
    # Map known fonts to their configurations
    if (font_name == "Source Sans 3" || font_name == "Source Sans Pro") {
      fonts <- c(fonts, list(list(
        family = "Source Sans 3",
        source = "google",
        weight = c(300, 400, 600, 700)
      )))
    } else if (font_name == "Open Sans") {
      fonts <- c(fonts, list(list(
        family = "Open Sans",
        source = "google",
        weight = c(300, 400, 600, 700)
      )))
    } else if (font_name == "Source Code Pro") {
      fonts <- c(fonts, list(list(
        family = "Source Code Pro",
        source = "google"
      )))
    }
  }

  return(fonts)
}

#' Resolve asset file path
#'
#' @description
#' Resolves paths to asset files (images, logos, etc.) in the package.
#' Checks for absolute paths first, then looks in package \code{inst/www/img/}
#' and \code{inst/www/} directories. Used by theme-aware images (e.g. navbar and
#' footer logos) so the correct asset is served for the current theme.
#'
#' @param asset Character string or NULL. Asset filename or full path.
#'   If a filename, will look in \code{inst/www/img/} first (when
#'   \code{subdir = "img"}), then \code{inst/www/}.
#' @param subdir Character string. Subdirectory within \code{www/} to search.
#'   Default: \code{"img"}.
#'
#' @return Character string. URL path with forward slashes (e.g.
#'   \code{phsshiny/img/phs-logo.svg}), or NULL if not found. Returned paths
#'   are suitable for \code{src} attributes and theme-aware image switching.
#'
#' @examples
#' \dontrun{
#' # Look for logo in inst/www/img/
#' resolve_asset_path("phs-logo.svg")
#'
#' # Look in a different subdirectory
#' resolve_asset_path("icon.png", subdir = "icons")
#'
#' # Use absolute path
#' resolve_asset_path("/path/to/logo.png")
#' }
#'
#' @export
resolve_asset_path <- function(asset = NULL, subdir = "img") {
  if (is.null(asset) || asset == "") {
    return(NULL)
  }

  # If an absolute path and exists, use it directly (normalising for URL format)
  if (file.exists(asset)) {
    return(gsub("\\\\", "/", asset))
  }

  # Try in package www directory
  # First try subdirectory (e.g., www/img/)
  if (!is.null(subdir) && subdir != "") {
    asset_path <- system.file(
      "www", subdir, asset,
      package = "phsshiny",
      mustWork = FALSE
    )
    if (asset_path != "" && file.exists(asset_path)) {
      # Return path with resource prefix (forward slashes for URL)
      return(paste("phsshiny", subdir, asset, sep = "/"))
    }
  }

  # Try directly in www/
  asset_path <- system.file(
    "www", asset,
    package = "phsshiny",
    mustWork = FALSE
  )
  if (asset_path != "" && file.exists(asset_path)) {
    return(paste("phsshiny", asset, sep = "/"))
  }

  # Not found
  return(NULL)
}

#' Theme-aware image for light/dark mode
#'
#' Returns an \code{<img>} tag that switches its \code{src} based on the
#' resolved theme (\code{data-phs-resolved-theme} on the document). Both
#' image paths are provided explicitly; the PHS theme mode script reads the
#' resolved theme and sets \code{src} accordingly. No path derivation in JS.
#'
#' When \code{asset_dark} is provided, light mode uses \code{asset_light} and
#' dark mode uses \code{asset_dark}. When \code{asset_dark} is \code{NULL},
#' \code{asset_light} is used for all theme modes (single image).
#'
#' @param asset_light Character. Light-mode asset filename (e.g.
#'   \code{"phs-logo.svg"}) or full path. Resolved via
#'   \code{\link{resolve_asset_path}()}. Required.
#' @param asset_dark Character or NULL. Dark-mode asset filename (e.g.
#'   \code{"phs-logo-white.svg"}) or full path. If NULL, \code{asset_light} is
#'   used for all themes. Optional.
#' @param alt Character. Alt text for the image. Required (accessibility).
#' @param class Character. CSS class(es) for the image.
#' @param subdir Character. Subdirectory within \code{www/}. Default to
#'   \code{"img"}.
#' @param ... Other attributes passed to \code{htmltools::tags$img()} (e.g.
#'   \code{height}, \code{width}).
#'
#' @return An \code{htmltools::tags$img} with \code{data-phs-asset-light} and
#'   optionally \code{data-phs-asset-dark}. The theme mode script reads
#'   \code{data-phs-resolved-theme} and sets \code{src}. Returns \code{NULL} if
#'   \code{asset_light} is not found.
#'
#' @seealso \code{\link{resolve_asset_path}()} for resolving asset paths;
#'   \code{\link{page_phs_dashboard}()} enables theme mode by default. The
#'   resolved theme is set as \code{data-phs-resolved-theme} on the document.
#'
#' @examples
#' \dontrun{
#' # Navbar logo: light and dark paths (from www/img)
#' phs_theme_aware_img(
#'   "phs-logo.svg",
#'   "phs-logo-white.svg",
#'   alt = "PHS",
#'   class = "navbar-logo",
#'   height = "40"
#' )
#'
#' # Footer OGL logo: light and dark paths
#' phs_theme_aware_img(
#'   "ogl-logo.svg",
#'   "ogl-logo-white.svg",
#'   alt = "Open Government Licence",
#'   class = "phs-footer-ogl-logo",
#'   height = "20"
#' )
#'
#' # Single image for all themes (omit asset_dark)
#' phs_theme_aware_img("brand-icon.png", alt = "Brand", class = "icon")
#' }
#'
#' @export
phs_theme_aware_img <- function(
  asset_light,
  asset_dark = NULL,
  alt,
  class = "",
  subdir = "img",
  ...
) {
  if (is.null(asset_light) || asset_light == "") {
    return(NULL)
  }
  light_path <- resolve_asset_path(asset_light, subdir = subdir)
  if (is.null(light_path)) {
    return(NULL)
  }
  dark_path <- NULL
  if (!is.null(asset_dark) && asset_dark != "") {
    dark_path <- resolve_asset_path(asset_dark, subdir = subdir)
  }
  img_attrs <- list(
    src = light_path,
    alt = alt,
    class = class,
    `data-phs-asset-light` = light_path,
    ...
  )
  if (!is.null(dark_path)) {
    img_attrs[["data-phs-asset-dark"]] <- dark_path
  }
  do.call(htmltools::tags$img, img_attrs)
}
