# Set dev mode for the current session (in development)

Sets `options(phsshiny.dev_mode = enabled)` so subsequent calls to
[`phs_dev_mode()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_mode.md)
return the requested state. Pass `NULL` to clear the override and revert
to environment-driven resolution.

## Usage

``` r
phs_dev_mode_set(enabled)
```

## Arguments

- enabled:

  `TRUE`, `FALSE`, or `NULL` to clear.

## Value

Invisibly returns the previous option value.

## See also

[`phs_dev_mode()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_mode.md)

Other dev:
[`phs_dev_mode()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_mode.md)
