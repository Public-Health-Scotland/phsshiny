#' Load PHS application configuration
#'
#' @description
#' Loads and merges configuration from a three-layer hierarchy:
#' 1. Package defaults (\code{inst/config/default-config.yml})
#' 2. Environment-specific overrides (production, development, etc.)
#' 3. App-level configuration (provided via \code{config} parameter)
#'
#' Later layers override earlier ones, allowing customisation while
#' maintaining sensible defaults.
#'
#' @param config List or character string. App-level configuration.
#'   If a character string, treated as a path to a YAML file.
#'   If a list, used directly. If NULL, only package defaults are used.
#' @param env Character string. Environment name for environment-specific
#'   overrides. Common values: "default", "production", "development".
#'   Default: "default".
#'
#' @return A list containing the merged configuration.
#'
#' @details
#' The configuration system uses the \code{config} package conventions. Each
#' configuration file can contain multiple environment sections:
#'
#' ```yaml
#' default:
#'   theme:
#'     preset: "phs"
#'
#' production:
#'   inherits: default
#'   performance:
#'     cache_assets: true
#'
#' development:
#'   inherits: default
#'   performance:
#'     cache_assets: false
#' ```
#'
#' @section Configuration Keys:
#' \describe{
#'   \item{theme}{Theme settings (preset, brand, colors)}
#'   \item{compliance}{Compliance page settings (accessibility, privacy)}
#'   \item{performance}{Performance options (lazy loading, caching)}
#'   \item{layout}{Layout constraints (max_width, padding)}
#'   \item{metadata}{Metadata display options (version, data_updated)}
#'   \item{data}{Data contract policy (contract_level)}
#' }
#'
#' @examples
#' \dontrun{
#' # Load default configuration
#' config <- phs_config()
#'
#' # Load with app-level overrides
#' config <- phs_config(
#'   config = list(
#'     theme = list(preset = "phs-dark"),
#'     metadata = list(show_version = TRUE)
#'   )
#' )
#'
#' # Load from YAML file
#' config <- phs_config(config = "app-config.yml")
#'
#' # Load for specific environment
#' config <- phs_config(env = "production")
#' }
#'
#' @seealso \code{\link{phs_config_get}()}
#'
#' @importFrom yaml read_yaml
#' @family config
#' @keywords internal
phs_config <- function(config = NULL, env = "default") {
  validate_string(env, "env")

  # Load package defaults
  default_path <- system.file("config", "default-config.yml", package = "phsshiny")

  if (default_path == "" || !file.exists(default_path)) {
    warning("Could not find default configuration file. Using built-in defaults.")
    defaults <- get_builtin_defaults()
  } else {
    all_defaults <- yaml::read_yaml(default_path)
    # Get environment-specific config or default
    defaults <- all_defaults[[env]] %||% all_defaults[["default"]] %||% list()
  }

  # Process app-level config
  app_config <- list()
  if (!is.null(config)) {
    if (is.character(config)) {
      # It's a file path
      if (file.exists(config)) {
        all_app_config <- yaml::read_yaml(config)
        app_config <- all_app_config[[env]] %||% all_app_config[["default"]] %||% list()
      } else {
        warning("Configuration file not found: ", config)
      }
    } else if (is.list(config)) {
      app_config <- config
    } else {
      warning("Invalid config type. Expected list or file path.")
    }
  }

  # Merge configurations (app overrides defaults)
  merged <- merge_config(defaults, app_config)

  # Store in package environment for retrieval
  assign("current_config", merged, envir = phs_config_env)

  return(merged)
}

#' Get a configuration value by key
#'
#' @description
#' Retrieves a specific configuration value from the current configuration.
#' Supports nested keys using dot notation (e.g., "theme.preset").
#'
#' @param key Character string. Configuration key. Use dots for nested values
#'   (e.g., "theme.preset", "compliance.accessibility_statement.enabled").
#' @param default Default value to return if key is not found.
#' @param config List. Optional configuration to query. If NULL, uses the
#'   current configuration loaded by \code{phs_config()}.
#'
#' @return The configuration value, or \code{default} if not found.
#'
#' @examples
#' \dontrun{
#' # Load configuration first
#' phs_config()
#'
#' # Get theme preset
#' preset <- phs_config_get("theme.preset", default = "phs")
#'
#' # Get nested value
#' show_version <- phs_config_get("metadata.show_version", default = TRUE)
#'
#' # Query specific config
#' my_config <- phs_config(config = "my-app.yml")
#' value <- phs_config_get("custom.setting", config = my_config)
#' }
#'
#' @seealso \code{\link{phs_config}()}
#'
#' @family config
#' @export
phs_config_get <- function(key, default = NULL, config = NULL) {
  validate_string(key, "key")
  validate_list(config, "config", allow_null = TRUE)

  # Use provided config or get from environment
  if (is.null(config)) {
    config <- tryCatch(
      get("current_config", envir = phs_config_env),
      error = function(e) {
        # No config loaded, load defaults
        phs_config()
      }
    )
  }

  # Split key by dots
  keys <- strsplit(key, "\\.")[[1]]

  # Navigate to value
  value <- config
  for (k in keys) {
    if (is.list(value) && k %in% names(value)) {
      value <- value[[k]]
    } else {
      return(default)
    }
  }

  return(value)
}

#' Set a configuration value
#'
#' @description
#' Sets a configuration value in the current configuration. Primarily used
#' for runtime configuration changes.
#'
#' @param key Character string. Configuration key (dot notation supported).
#' @param value The value to set.
#'
#' @return Invisibly returns the updated configuration.
#'
#' @examples
#' \dontrun{
#' # Set a value
#' phs_config_set("metadata.show_version", TRUE)
#'
#' # Set nested value
#' phs_config_set("theme.preset", "phs-dark")
#' }
#'
#' @seealso \code{\link{phs_config}()}, \code{\link{phs_config_get}()}
#'
#' @family config
#' @export
phs_config_set <- function(key, value) {
  validate_string(key, "key")

  # Get current config
  config <- tryCatch(
    get("current_config", envir = phs_config_env),
    error = function(e) {
      phs_config()
    }
  )

  # Split key by dots
  keys <- strsplit(key, "\\.")[[1]]

  # Set value at nested path
  if (length(keys) == 1) {
    config[[keys[1]]] <- value
  } else {
    # Navigate and set
    set_nested_value <- function(lst, keys, val) {
      if (length(keys) == 1) {
        lst[[keys[1]]] <- val
        return(lst)
      }
      if (is.null(lst[[keys[1]]])) {
        lst[[keys[1]]] <- list()
      }
      lst[[keys[1]]] <- set_nested_value(lst[[keys[1]]], keys[-1], val)
      return(lst)
    }
    config <- set_nested_value(config, keys, value)
  }

  # Store updated config
  assign("current_config", config, envir = phs_config_env)

  return(invisible(config))
}

#' Deep merge two configuration lists
#'
#' @param base List. Base configuration.
#' @param override List. Override configuration.
#'
#' @return List. Merged configuration.
#'
#' @keywords internal
merge_config <- function(base, override) {
  if (!is.list(override) || length(override) == 0) {
    return(base)
  }

  for (name in names(override)) {
    if (is.list(override[[name]]) && name %in% names(base) && is.list(base[[name]])) {
      # Recursively merge nested lists
      base[[name]] <- merge_config(base[[name]], override[[name]])
    } else {
      # Override value
      base[[name]] <- override[[name]]
    }
  }

  return(base)
}

#' Get built-in default configuration
#'
#' @return List. Default configuration values.
#'
#' @keywords internal
get_builtin_defaults <- function() {
  list(
    theme = list(
      preset = "phs",
      brand = NULL
    ),
    compliance = list(
      accessibility_statement = list(
        enabled = TRUE,
        contact_email = "phs.otherformats@phs.scot",
        compliance_status = "partial"
      ),
      privacy_notice = list(
        enabled = TRUE
      ),
      about_data = list(
        enabled = TRUE
      )
    ),
    performance = list(
      lazy_load = TRUE,
      cache_assets = TRUE,
      minify_css = TRUE,
      minify_js = TRUE
    ),
    layout = list(
      max_width = 1200,
      content_padding = 16
    ),
    metadata = list(
      show_version = TRUE,
      show_data_updated = TRUE,
      show_contact = FALSE
    )
  )
}

# Package environment for storing configuration
phs_config_env <- new.env(parent = emptyenv())
