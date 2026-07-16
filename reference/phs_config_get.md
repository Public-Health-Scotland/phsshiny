# Get a configuration value by key

Retrieves a specific configuration value from the current configuration.
Supports nested keys using dot notation (e.g., "theme.preset").

## Usage

``` r
phs_config_get(key, default = NULL, config = NULL)
```

## Arguments

- key:

  Character string. Configuration key. Use dots for nested values (e.g.,
  "theme.preset", "compliance.accessibility_statement.enabled").

- default:

  Default value to return if key is not found.

- config:

  List. Optional configuration to query. If NULL, uses the current
  configuration loaded by
  [`phs_config()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config.md).

## Value

The configuration value, or `default` if not found.

## See also

[`phs_config()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config.md)

Other config:
[`phs_config()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config.md),
[`phs_config_set()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config_set.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Load configuration first
phs_config()

# Get theme preset
preset <- phs_config_get("theme.preset", default = "phs")

# Get nested value
show_version <- phs_config_get("metadata.show_version", default = TRUE)

# Query specific config
my_config <- phs_config(config = "my-app.yml")
value <- phs_config_get("custom.setting", config = my_config)
} # }
```
