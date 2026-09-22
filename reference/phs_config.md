# Load PHS application configuration

Loads and merges configuration from a three-layer hierarchy: 1. Package
defaults (`inst/config/default-config.yml`) 2. Environment-specific
overrides (production, development, etc.) 3. App-level configuration
(provided via `config` parameter)

Later layers override earlier ones, allowing customisation while
maintaining sensible defaults.

## Usage

``` r
phs_config(config = NULL, env = "default")
```

## Arguments

- config:

  List or character string. App-level configuration. If a character
  string, treated as a path to a YAML file. If a list, used directly. If
  NULL, only package defaults are used.

- env:

  Character string. Environment name for environment-specific overrides.
  Common values: "default", "production", "development". Default:
  "default".

## Value

A list containing the merged configuration.

## Details

The configuration system uses the `config` package conventions. Each
configuration file can contain multiple environment sections:

“\`yaml default: theme: preset: "phs"

production: inherits: default performance: cache_assets: true

development: inherits: default performance: cache_assets: false “\`

## Configuration Keys

- theme:

  Theme settings (preset, brand, colors)

- compliance:

  Compliance page settings (accessibility, privacy)

- performance:

  Performance options (lazy loading, caching)

- layout:

  Layout constraints (max_width, padding)

- metadata:

  Metadata display options (version, data_updated)

- data:

  Data contract policy (contract_level)

## See also

[`phs_config_get()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config_get.md)

Other config:
[`phs_config_get()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config_get.md),
[`phs_config_set()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config_set.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Load default configuration
config <- phs_config()

# Load with app-level overrides
config <- phs_config(
  config = list(
    theme = list(preset = "phs-dark"),
    metadata = list(show_version = TRUE)
  )
)

# Load from YAML file
config <- phs_config(config = "app-config.yml")

# Load for specific environment
config <- phs_config(env = "production")
} # }
```
