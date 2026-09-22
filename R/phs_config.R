# One place for the file's location, so tests can point it elsewhere.
default_config_path <- function() {
  system.file("config", "default-config.yml", package = "phsshiny")
}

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
#'   app:
#'     banner:
#'       enabled: false
#'
#' production:
#'   inherits: default
#'   compliance:
#'     about_statistics:
#'       enabled: true
#'
#' development:
#'   inherits: default
#'   compliance:
#'     about_statistics:
#'       enabled: false
#' ```
#'
#' @section Configuration Keys:
#' Every key, its default and what reads it is listed in \code{vignette("configuration")}.
#'
#' @examples
#' \dontrun{
#' # Load default configuration
#' config <- phs_config()
#'
#' # Load with app-level overrides
#' config <- phs_config(
#'   config = list(
#'     app = list(banner = list(type = "beta"))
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
  default_path <- default_config_path()

  if (default_path == "" || !file.exists(default_path)) {
    stop(
      "phsshiny's default-config.yml was not found in the installed package. ",
      "Reinstall the package.",
      call. = FALSE
    )
  }
  all_defaults <- yaml::read_yaml(default_path)
  # Get environment-specific config or default
  defaults <- all_defaults[[env]] %||% all_defaults[["default"]] %||% list()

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

  merged
}

#' The configuration currently in force
#'
#' @description
#' Reads the configuration \code{phs_config()} last stored. When nothing
#' has been loaded yet it loads the defaults. Callers that want the
#' configuration in force use this rather than calling \code{phs_config()},
#' which reloads and replaces whatever the app had already put in place.
#'
#' @return A list, the merged configuration.
#' @keywords internal
current_config <- function() {
  tryCatch(
    get("current_config", envir = phs_config_env),
    error = function(e) phs_config()
  )
}

#' Get a configuration value by key
#'
#' @description
#' Retrieves a specific configuration value from the current configuration.
#' Supports nested keys using dot notation (e.g., "app.banner.type").
#'
#' @param key Character string. Configuration key. Use dots for nested values
#'   (e.g., "app.banner.type", "compliance.accessibility_statement.enabled").
#' @param default Value returned when the key is absent. Leave it out to make
#'   an absent key an error that names the nearest real key, which is what
#'   you want for a key the package defines. Supply it when reading a key
#'   your own configuration may or may not define.
#' @param config List. Optional configuration to query. If NULL, uses the
#'   current configuration loaded by \code{phs_config()}.
#'
#' @return The configuration value, or \code{default} when the key is
#'   absent and a default was supplied. An absent key with no
#'   \code{default} is an error naming the nearest real key.
#'
#' @examples
#' \dontrun{
#' # Load configuration first
#' phs_config()
#'
#' # Get the banner type
#' banner_type <- phs_config_get("app.banner.type", default = "test")
#'
#' # Get nested value
#' banner_enabled <- phs_config_get("app.banner.enabled", default = FALSE)
#'
#' # Query specific config
#' my_config <- phs_config(config = "my-app.yml")
#' value <- phs_config_get("custom.setting", default = NULL, config = my_config)
#' }
#'
#' @seealso \code{\link{phs_config}()}
#'
#' @family config
#' @export
phs_config_get <- function(key, default, config = NULL) {
  validate_string(key, "key")
  validate_list(config, "config", allow_null = TRUE)

  config <- config %||% current_config()

  # Split key by dots
  keys <- strsplit(key, "\\.")[[1]]

  # Navigate to value
  value <- config
  for (k in keys) {
    if (is.list(value) && k %in% names(value)) {
      value <- value[[k]]
    } else {
      if (!missing(default)) {
        return(default)
      }
      stop_unknown_config_key(key, config)
    }
  }

  value
}

# An absent key with no default is a typo until proven otherwise. Name the
# closest real key so the fix is one edit rather than a search.
stop_unknown_config_key <- function(key, config) {
  known <- flatten_config_keys(config)
  if (length(known) == 0L) {
    stop(
      sprintf(
        "Configuration key '%s' was requested from a configuration with no keys. ",
        key
      ),
      "Pass the merged configuration from phs_config().",
      call. = FALSE
    )
  }
  distance <- utils::adist(key, known)[1, ]
  nearest <- known[which.min(distance)]
  stop(
    sprintf("Configuration key '%s' does not exist. Did you mean '%s'?", key, nearest),
    call. = FALSE
  )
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
#' phs_config_set("app.banner.enabled", TRUE)
#'
#' # Set nested value
#' phs_config_set("app.banner.type", "beta")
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
      lst
    }
    config <- set_nested_value(config, keys, value)
  }

  # Store updated config
  assign("current_config", config, envir = phs_config_env)

  invisible(config)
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
      # Single-bracket assignment of a one-element list, because
      # `base[[name]] <- NULL` would drop the key instead of setting it.
      # An app is entitled to say a key is deliberately empty, and the
      # strict read that follows would otherwise call that a typo.
      base[name] <- list(override[[name]])
    }
  }

  base
}

#' List every leaf key path in a configuration
#'
#' @description
#' A leaf is a value rather than a container, and each key returned is the
#' dot-separated path of container names leading to it.
#'
#' @param config A nested list as returned by \code{phs_config()}.
#' @param prefix Character. Path built so far, used by the recursion.
#' @return Character vector of dot-separated paths, one per leaf.
#' @keywords internal
flatten_config_keys <- function(config, prefix = character()) {
  if (!is.list(config)) {
    return(paste(prefix, collapse = "."))
  }
  if (length(config) == 0L) {
    return(character(0))
  }
  if (is.null(names(config))) {
    return(paste(prefix, collapse = "."))
  }
  unlist(lapply(names(config), function(name) {
    flatten_config_keys(config[[name]], c(prefix, name))
  }), use.names = FALSE)
}

#' Split a yaml value from its trailing comment, respecting quotes
#'
#' @description
#' A value that starts with a double or single quote mark runs up to the
#' next occurrence of that same mark, since this file never escapes a
#' quote inside a quoted value. A \code{#} inside that span is part of the
#' value, not the start of a comment. A value that does not start with a
#' quote mark splits at the first \code{#}.
#'
#' @param rest The text of a yaml line after \code{key: }.
#' @return A list with \code{value} and \code{trailing} (the comment text,
#'   or \code{""} when there is none).
#' @keywords internal
split_value_and_comment <- function(rest) {
  quote_char <- substr(rest, 1, 1)
  if (quote_char %in% c("\"", "'")) {
    close_offset <- regexpr(quote_char, substr(rest, 2, nchar(rest)), fixed = TRUE)
    if (close_offset > 0) {
      close_pos <- close_offset + 1L
      value <- trimws(substr(rest, 1, close_pos))
      remainder <- substr(rest, close_pos + 1L, nchar(rest))
      trailing <- if (grepl("#", remainder)) trimws(sub("^[^#]*#\\s?", "", remainder)) else ""
      return(list(value = value, trailing = trailing))
    }
  }
  trailing <- if (grepl("#", rest)) trimws(sub("^[^#]*#\\s?", "", rest)) else ""
  value <- trimws(sub("\\s*#.*$", "", rest))
  list(value = value, trailing = trailing)
}

#' Read the configuration reference from the default yaml's comments
#'
#' @description
#' Walks \code{inst/config/default-config.yml} line by line. Every leaf
#' key is described either by a trailing comment on its own line or by
#' the comment lines directly above it. The article
#' \code{vignette("configuration")} renders the result, and a test keeps
#' every key described, so the documentation is the file rather than a
#' copy of it.
#'
#' @param path Path to the yaml file to read. Defaults to the package's
#'   own \code{inst/config/default-config.yml}, by way of
#'   \code{default_config_path()}. Tests point this at a small temporary
#'   file to exercise the parser without touching the real defaults.
#' @return A data frame with columns \code{key}, \code{default} and
#'   \code{description}, one row per leaf key.
#' @keywords internal
config_reference <- function(path = default_config_path()) {
  lines <- readLines(path, warn = FALSE)
  rows <- list()
  key_path <- character()
  pending <- character()

  for (line in lines) {
    if (grepl("^\\s*$", line)) {
      pending <- character()
      next
    }
    if (grepl("^\\s*#", line)) {
      pending <- c(pending, sub("^\\s*#\\s?", "", line))
      next
    }
    indent <- nchar(sub("^(\\s*).*$", "\\1", line)) / 2
    body <- sub("^\\s*", "", line)
    key <- sub(":.*$", "", body)
    rest <- sub("^[^:]+:\\s*", "", body)
    split <- split_value_and_comment(rest)
    key_path <- c(key_path[seq_len(min(indent, length(key_path)))], key)
    if (nzchar(split$value)) {
      description <- if (nzchar(split$trailing)) split$trailing else paste(pending, collapse = " ")
      rows[[length(rows) + 1L]] <- data.frame(
        key = paste(key_path[-1L], collapse = "."),
        default = gsub("^[\"']|[\"']$", "", split$value),
        description = description,
        stringsAsFactors = FALSE
      )
    }
    pending <- character()
  }
  do.call(rbind, rows)
}

# Package environment for storing configuration
phs_config_env <- new.env(parent = emptyenv())
