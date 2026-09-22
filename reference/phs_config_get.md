# Get a configuration value by key

Retrieves a specific configuration value from the current configuration.
Supports nested keys using dot notation (e.g., "app.banner.type").

## Usage

``` r
phs_config_get(key, default, config = NULL)
```

## Arguments

- key:

  Character string. Configuration key. Use dots for nested values (e.g.,
  "app.banner.type", "compliance.accessibility_statement.enabled").

- default:

  Value returned when the key is absent. Leave it out to make an absent
  key an error that names the nearest real key, which is what you want
  for a key the package defines. Supply it when reading a key your own
  configuration may or may not define.

- config:

  List. Optional configuration to query. If NULL, uses the current
  configuration loaded by
  [`phs_config()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config.md).

## Value

The configuration value, or `default` when the key is absent and a
default was supplied. An absent key with no `default` is an error naming
the nearest real key.

## See also

[`phs_config()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config.md)

Other config:
[`phs_config()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config.md),
[`phs_config_set()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config_set.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Load configuration first
phs_config()

# Get the banner type
banner_type <- phs_config_get("app.banner.type", default = "test")

# Get nested value
banner_enabled <- phs_config_get("app.banner.enabled", default = FALSE)

# Query specific config
my_config <- phs_config(config = "my-app.yml")
value <- phs_config_get("custom.setting", default = NULL, config = my_config)
} # }
```
