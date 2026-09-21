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
#' @keywords internal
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
  yaml_data <- build_yaml_structure(
    parsed, meta,
    version = read_description_version(pkg_paths$description)
  )

  # Convert to YAML string
  # Use write_yaml then read back for consistent formatting
  temp_file <- tempfile(fileext = ".yml")
  yaml::write_yaml(yaml_data, temp_file, indent = 2)
  yaml_string <- paste(readLines(temp_file, warn = FALSE), collapse = "\n")
  unlink(temp_file)

  # Write to file or return string
  if (!write_to_file) {
    yaml_string
  } else {
    # Ensure directory exists
    output_dir <- dirname(output_path)
    if (!dir.exists(output_dir)) {
      dir.create(output_dir, recursive = TRUE)
    }
    writeLines(yaml_string, output_path)
    message("Brand YAML generated: ", output_path)
    invisible(yaml_string)
  }
}

#' Find package file paths
#'
#' @description
#' Locates the SCSS and YAML file paths, working both during package development
#' and when the package is installed.
#'
#' @return List with \code{scss}, \code{yaml} and \code{description} paths.
#'   Any of them is NULL when it cannot be found.
#'
#' @keywords internal
find_package_paths <- function() {
  scss_path <- NULL
  yaml_path <- NULL
  description_path <- NULL

  # Try 1: Check if in a development environment (inst directory exists)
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
      description_path <- file.path(root, "DESCRIPTION")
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

  # The version stamped into the brand file must follow the DESCRIPTION
  # that sits beside the SCSS being parsed. In development that is the
  # source tree, which may be ahead of whatever copy is installed. Only an
  # installed package falls back to its own installed DESCRIPTION.
  if (is.null(description_path) || !file.exists(description_path)) {
    installed_description <- system.file("DESCRIPTION", package = "phsshiny")
    description_path <- if (installed_description != "") {
      installed_description
    } else {
      NULL
    }
  }

  list(scss = scss_path, yaml = yaml_path, description = description_path)
}

#' Read the package version from a DESCRIPTION file
#'
#' @param path Character or NULL. Path to a DESCRIPTION file.
#'
#' @return Character. The version string, or "unknown" when no file is
#'   available, so the brand file still validates.
#'
#' @keywords internal
read_description_version <- function(path) {
  if (is.null(path) || !file.exists(path)) {
    return("unknown")
  }
  as.character(read.dcf(path, fields = "Version")[1, "Version"])
}

#' Parse SCSS variables from file content
#'
#' @param scss_content Character vector. Lines of SCSS file.
#'
#' @return List with parsed variables.
#'
#' @keywords internal
parse_scss_variables <- function(scss_content) {
  # Preserve original content for functions that need comments (e.g. spacing scale)
  scss_content_original <- scss_content

  # Remove comments and empty lines for variable parsing
  scss_content <- gsub("//.*$", "", scss_content) # single-line comments
  scss_content <- scss_content[!grepl("^\\s*$", scss_content)] # empty lines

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
      } else if (var_name %in% c(
        "primary", "secondary", "tertiary", "success", "warning",
        "danger", "info", "background", "foreground"
      )) {
        # Semantic colour mappings
        semantic_colors[[var_name]] <- var_value
      }
    }
  }

  # Parse spacing scale map (using original content that retains comments)
  spacing_scale <- parse_spacing_scale(scss_content_original)

  # Resolve semantic colour references
  semantic_colors <- resolve_color_references(semantic_colors, variables)

  list(
    variables = variables,
    color_palette = color_palette,
    semantic_colors = semantic_colors,
    spacing = c(spacing, list(scale = spacing_scale)),
    typography = typography,
    layout = layout
  )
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
    return(c(4, 8, 12, 16, 24, 32, 48, 64)) # Default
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
      brace_count <- brace_count +
        nchar(gsub("[^(]", "", line)) - nchar(gsub("[^)]", "", line))
      if (brace_count <= 0 && grepl("\\)", line)) {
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

  # Secondary fallback: extract from multiplier expressions (e.g. $base * 2)
  for (line in scale_lines) {
    mult_match <- regmatches(line, regexec("\\*\\s*(\\d+)", line))
    if (length(mult_match[[1]]) > 1) {
      scale_values <- c(scale_values, as.numeric(mult_match[[1]][2]) * 4)
    }
  }

  if (length(scale_values) > 0) {
    return(scale_values)
  }

  # Final fallback: hardcoded default scale
  c(4, 8, 12, 16, 24, 32, 48, 64)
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

  resolved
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
resolve_color_to_hex <- function(color_ref, variables, max_depth = 10,
                                 .seen = character(0)) {
  # Recursion depth guard
  if (length(.seen) >= max_depth) {
    warning(
      "Maximum colour resolution depth (", max_depth, ") reached for: ",
      color_ref,
      call. = FALSE
    )
    return(color_ref)
  }

  # Remove $ prefix if present
  var_name <- gsub("^\\$", "", color_ref)

  # Circular reference guard
  if (var_name %in% .seen) {
    warning(
      "Circular colour reference detected: ",
      paste(.seen, collapse = " -> "), " -> ", var_name,
      call. = FALSE
    )
    return(color_ref)
  }

  # If it's already a hex value, return it
  if (grepl("^#[0-9a-fA-F]{3,6}$", color_ref)) {
    return(toupper(color_ref))
  }

  # If it's a variable reference, resolve it
  if (var_name %in% names(variables)) {
    value <- variables[[var_name]]
    seen_next <- c(.seen, var_name)

    # Recursively resolve if it's another reference
    if (grepl("^\\$", value)) {
      return(resolve_color_to_hex(value, variables,
        max_depth = max_depth, .seen = seen_next
      ))
    }
    # If it's a hex value, return it
    if (grepl("^#[0-9a-fA-F]{3,6}$", value)) {
      return(toupper(value))
    }
    # Otherwise, try to resolve as another variable name
    return(resolve_color_to_hex(value, variables,
      max_depth = max_depth, .seen = seen_next
    ))
  }

  # If we can't resolve it, return the original
  color_ref
}

#' Resolve SCSS function expressions to concrete values
#'
#' Resolves expressions like `map-get($phs-spacing-scale, 4)` to their
#' computed values (e.g., `16px`). Falls through for values that are not
#' SCSS function calls.
#'
#' @param value Character string. A value that may contain SCSS function calls.
#' @param spacing_base Numeric. Base spacing unit in pixels. Default 4.
#'
#' @return Character string. The resolved value, or the original if not an SCSS
#'   function.
#'
#' @keywords internal
resolve_scss_functions <- function(value, spacing_base = 4) {
  if (!is.character(value) || length(value) != 1) {
    return(value)
  }

  # Resolve map-get($phs-spacing-scale, N) -> N * base px
  map_get_match <- regmatches(
    value,
    regexec("map-get\\(\\$phs-spacing-scale,\\s*(\\d+)\\)", value)
  )
  if (length(map_get_match[[1]]) > 1) {
    index <- as.numeric(map_get_match[[1]][2])
    return(paste0(index * spacing_base, "px"))
  }

  value
}

#' Build YAML structure from parsed SCSS
#'
#' @param parsed List. Parsed SCSS variables.
#' @param meta List. Metadata to include.
#' @param version Character. Package version to stamp into the default
#'   metadata. Ignored when \code{meta} is supplied.
#'
#' @return List. YAML structure.
#'
#' @keywords internal
build_yaml_structure <- function(parsed, meta = NULL, version = "unknown") {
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
      version = version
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
      if (!short_name %in% c("dark-grey", "liberty")) { # Skip some mappings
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

  # Resolve SCSS function expressions in layout values
  resolved_layout <- parsed$layout
  if (is.list(resolved_layout)) {
    for (key in names(resolved_layout)) {
      resolved_layout[[key]] <- resolve_scss_functions(resolved_layout[[key]])
    }
  }

  # Build final YAML structure
  yaml_structure <- list(
    meta = meta,
    color = color_structure,
    typography = typography_structure,
    spacing = parsed$spacing,
    layout = resolved_layout
  )

  yaml_structure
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

  fonts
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
#' @keywords internal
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
  NULL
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
#' @seealso \code{\link{resolve_asset_path}()} for resolving asset paths.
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

# ==============================================================================
# Theme token extraction and build helpers
# ==============================================================================

#' Extract first font name from comma-separated font stack
#'
#' @param font_stack Character string. Comma-separated font family stack,
#'   possibly with quotes (e.g., \code{'"Source Sans 3", "Open Sans", sans-serif'}).
#'
#' @return Character string. First font family name, unquoted and trimmed.
#'
#' @keywords internal
extract_first_font_name <- function(font_stack) {
  if (is.null(font_stack) || font_stack == "") {
    return("Source Sans 3")
  }
  trimws(strsplit(gsub('["\']', "", font_stack), ",")[[1]][1])
}

#' Collect ordered SCSS file paths from the package
#'
#' Returns the paths to the three SCSS files in the order they must be
#' included: tokens, theme modes, then base styles. Only files that exist
#' on disk are returned.
#'
#' @return Character vector of absolute file paths.
#'
#' @keywords internal
collect_scss_file_paths <- function() {
  # CRITICAL: Order must match phsshiny.scss imports
  # phs-base.scss MUST come before phs-theme-modes.scss because
  # phs-theme-modes.scss uses $card-radius defined in phs-base.scss
  scss_names <- c(
    "phs-brand.scss",
    "phs-base.scss", # Bootstrap overrides + $card-radius
    "phs-theme-modes.scss", # CSS custom properties (uses $card-radius)
    "phs-components.scss"
  )
  paths <- vapply(scss_names, function(f) {
    system.file("sass", f, package = "phsshiny")
  }, character(1))
  paths[paths != "" & file.exists(paths)]
}

#' Expand SCSS imports in a file
#'
#' @description
#' Recursively reads a SCSS file and expands any \code{@import} statements by
#' inlining the imported file content. This is necessary when combining SCSS
#' files into a single string for passing to \code{bslib::bs_add_rules()},
#' which loses the file path context needed for import resolution.
#'
#' @param file_path Character string. Absolute path to the SCSS file.
#'
#' @return Character vector. Lines of SCSS with imports expanded.
#'
#' @keywords internal
expand_scss_imports <- function(file_path) {
  if (!file.exists(file_path)) {
    return(character(0))
  }

  lines <- readLines(file_path, warn = FALSE)
  base_dir <- dirname(file_path)
  expanded_lines <- character(0)

  for (line in lines) {
    # Match @import statements: @import 'path' or @import "path"
    import_match <- regexpr("@import\\s+['\"]([^'\"]+)['\"]", line, perl = TRUE)

    if (import_match > 0) {
      # Extract the import path
      start_pos <- attr(import_match, "capture.start")[1]
      length_pos <- attr(import_match, "capture.length")[1]
      import_path <- substr(line, start_pos, start_pos + length_pos - 1)

      # Resolve the file path (add .scss if missing, handle partials with _)
      if (!grepl("\\.scss$", import_path)) {
        import_path <- paste0(import_path, ".scss")
      }

      # Try with underscore prefix for partials
      full_path <- file.path(base_dir, import_path)
      if (!file.exists(full_path)) {
        partial_path <- file.path(
          dirname(full_path),
          paste0("_", basename(full_path))
        )
        if (file.exists(partial_path)) {
          full_path <- partial_path
        }
      }

      # Recursively expand the imported file
      if (file.exists(full_path)) {
        imported_content <- expand_scss_imports(full_path)
        expanded_lines <- c(
          expanded_lines,
          paste0("// Imported from: ", import_path),
          imported_content,
          paste0("// End import: ", import_path)
        )
      } else {
        # Keep the original import if file not found (will error at compile time)
        expanded_lines <- c(expanded_lines, line)
      }
    } else {
      # Regular line, keep as-is
      expanded_lines <- c(expanded_lines, line)
    }
  }

  expanded_lines
}

#' Resolve a bg/fg colour value that may be hex or a variable reference
#'
#' @param value Character string. The colour value from parsed SCSS (may be
#'   hex, a bare variable name, or a \code{$}-prefixed reference).
#' @param all_vars Named list. All parsed SCSS variables.
#'
#' @return Character string. Resolved hex colour.
#'
#' @keywords internal
resolve_bg_fg_color <- function(value, all_vars) {
  if (is.null(value)) {
    return("#FFFFFF")
  }
  if (grepl("^#[0-9a-fA-F]{3,6}$", value)) {
    return(toupper(value))
  }
  resolve_color_to_hex(paste0("$", gsub("^\\$", "", value)), all_vars)
}

#' Extract standardised theme tokens from parsed SCSS data
#'
#' Converts the output of \code{\link{parse_scss_variables}()} into a
#' standardised token list consumed by \code{\link{build_phs_theme}()}.
#'
#' @param parsed List. Output from \code{parse_scss_variables()}.
#'
#' @return Named list with elements: \code{bg}, \code{fg}, \code{primary},
#'   \code{secondary}, \code{success}, \code{warning}, \code{danger},
#'   \code{info}, \code{base_font_name}, \code{heading_font_name}.
#'
#' @keywords internal
extract_theme_tokens <- function(parsed) {
  sc <- parsed$semantic_colors
  all_vars <- parsed$variables

  # Resolve semantic colours to hex
  resolve_semantic <- function(key, default) {
    resolve_color_to_hex(paste0("$", sc[[key]] %||% default), all_vars)
  }

  # Background / foreground need special handling (may be hex or variable)
  bg_value <- sc$background %||% all_vars$background %||% all_vars$bg
  fg_value <- sc$foreground %||% all_vars$foreground %||% all_vars$fg

  # Typography
  base_font <- parsed$typography$base$family %||%
    '"Source Sans 3", "Open Sans", sans-serif'
  heading_font <- parsed$typography$headings$family %||% base_font

  list(
    bg = resolve_bg_fg_color(bg_value, all_vars),
    fg = resolve_bg_fg_color(fg_value, all_vars),
    primary = resolve_semantic("primary", "phs-purple"),
    secondary = resolve_semantic("secondary", "phs-magenta"),
    success = resolve_semantic("success", "phs-green"),
    warning = resolve_semantic("warning", "phs-magenta"),
    danger = resolve_semantic("danger", "phs-rust"),
    info = resolve_semantic("info", "phs-teal"),
    base_font_name = extract_first_font_name(base_font),
    heading_font_name = extract_first_font_name(heading_font)
  )
}

#' Extract standardised theme tokens from YAML brand data
#'
#' Converts YAML brand data (e.g., from \code{_brand.yml}) into the same
#' standardised token list produced by \code{\link{extract_theme_tokens}()}.
#'
#' @param brand_tokens List. Output from \code{yaml::read_yaml()}.
#'
#' @return Named list with the same structure as
#'   \code{\link{extract_theme_tokens}()}.
#'
#' @keywords internal
extract_theme_tokens_from_yaml <- function(brand_tokens) {
  colors <- brand_tokens$color$palette

  # Resolve a colour name to its palette hex value
  resolve_yaml <- function(ref) {
    if (is.null(ref)) {
      return(NULL)
    }
    val <- colors[[ref]]
    if (is.null(val)) ref else toupper(val)
  }

  # Typography - handle heading/headings inconsistency
  base_font <- brand_tokens$typography$base$family %||%
    "Source Sans 3"
  heading_font <- brand_tokens$typography$heading$family %||%
    brand_tokens$typography$headings$family %||%
    base_font

  list(
    bg = resolve_yaml(brand_tokens$color$bg %||% "background") %||% "#FFFFFF",
    fg = resolve_yaml(brand_tokens$color$fg %||% "foreground") %||% "#333333",
    primary = resolve_yaml(brand_tokens$color$primary %||% "phs-purple"),
    secondary = resolve_yaml(brand_tokens$color$secondary %||% "phs-magenta"),
    success = resolve_yaml(brand_tokens$color$success %||% "phs-green"),
    warning = resolve_yaml(brand_tokens$color$warning %||% "phs-magenta"),
    danger = resolve_yaml(brand_tokens$color$danger %||% "phs-rust"),
    info = resolve_yaml(brand_tokens$color$info %||% "phs-teal"),
    base_font_name = extract_first_font_name(base_font),
    heading_font_name = extract_first_font_name(heading_font)
  )
}

#' Build a PHS theme from standardised tokens
#'
#' Shared theme constructor used by both the SCSS and YAML code paths
#' in \code{\link{phs_theme}()}. Accepts the token list produced by
#' \code{\link{extract_theme_tokens}()} or
#' \code{\link{extract_theme_tokens_from_yaml}()}, creates a
#' \code{bslib::bs_theme()}, attaches SCSS rules, and optionally
#' forces dark mode.
#'
#' @param tokens Named list. Theme colour/font tokens.
#' @param preset Character. \code{"phs"} or \code{"phs-dark"}.
#' @param ... Additional arguments forwarded to \code{bslib::bs_theme()}.
#'
#' @return A \code{bslib::bs_theme} object.
#'
#' @keywords internal
build_phs_theme <- function(tokens, preset = "phs", ...) {
  theme <- bslib::bs_theme(
    bg           = tokens$bg,
    fg           = tokens$fg,
    primary      = tokens$primary,
    secondary    = tokens$secondary,
    success      = tokens$success,
    warning      = tokens$warning,
    danger       = tokens$danger,
    info         = tokens$info,
    # The faces come from the package, not a font service. Asking a font
    # service for them here would put a network call inside application
    # construction, which fails the whole application rather than the
    # typeface when a server has no route out. The collection carries the
    # packaged stylesheet with it, so the theme delivers the typeface on
    # its own rather than relying on whoever assembles the page to attach
    # the files as well.
    base_font    = phs_font_collection(tokens$base_font_name),
    heading_font = phs_font_collection(tokens$heading_font_name),
    ...
  )

  # Flat design Bootstrap SASS overrides
  theme <- bslib::bs_add_variables(
    theme,
    "card-border-radius" = "2px",
    "card-box-shadow" = "none",
    "card-border-color" = tokens$border %||% "#cccccc",
    "card-cap-bg" = "transparent",
    "border-radius" = "2px",
    "border-radius-sm" = "2px",
    "border-radius-lg" = "4px",
    "table-striped-bg" = "transparent",
    "table-hover-bg" = "transparent",
    "table-border-color" = tokens$border %||% "#cccccc",
    .where = "defaults"
  )

  # Attach SCSS rules
  scss_file_paths <- collect_scss_file_paths()
  if (length(scss_file_paths) > 0) {
    # Expand imports recursively (critical for phs-components.scss subdirectory imports)
    scss_content <- lapply(scss_file_paths, expand_scss_imports)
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

  theme
}

# ==============================================================================
# Theme caching environment
# ==============================================================================

#' @keywords internal
phs_theme_env <- new.env(parent = emptyenv())


#' Invalidate theme cache
#'
#' @description
#' Clears all cached theme objects and parsed SCSS. Call this during
#' development when SCSS tokens have changed and the theme needs to be
#' rebuilt from scratch.
#'
#' @return Invisible \code{NULL}.
#'
#' @keywords internal
phs_invalidate_theme_cache <- function() {
  phs_theme_env$parsed_scss <- NULL
  phs_theme_env$theme_cache <- NULL
  invisible(NULL)
}
