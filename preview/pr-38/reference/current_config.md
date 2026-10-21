# The configuration currently in force

Reads the configuration
[`phs_config()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config.md)
last stored. When nothing has been loaded yet it loads the defaults.
Callers that want the configuration in force use this rather than
calling
[`phs_config()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config.md),
which reloads and replaces whatever the app had already put in place.

## Usage

``` r
current_config()
```

## Value

A list, the merged configuration.
