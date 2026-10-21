# List every leaf key path in a configuration

A leaf is a value rather than a container, and each key returned is the
dot-separated path of container names leading to it.

## Usage

``` r
flatten_config_keys(config, prefix = character())
```

## Arguments

- config:

  A nested list as returned by
  [`phs_config()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config.md).

- prefix:

  Character. Path built so far, used by the recursion.

## Value

Character vector of dot-separated paths, one per leaf.
