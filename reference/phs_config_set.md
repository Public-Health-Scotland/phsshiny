# Set a configuration value

Sets a configuration value in the current configuration. Primarily used
for runtime configuration changes.

## Usage

``` r
phs_config_set(key, value)
```

## Arguments

- key:

  Character string. Configuration key (dot notation supported).

- value:

  The value to set.

## Value

Invisibly returns the updated configuration.

## See also

[`phs_config()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config.md),
[`phs_config_get()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config_get.md)

Other config:
[`phs_config()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config.md),
[`phs_config_get()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config_get.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Set a value
phs_config_set("metadata.show_version", TRUE)

# Set nested value
phs_config_set("theme.preset", "phs-dark")
} # }
```
