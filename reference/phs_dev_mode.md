# Is dev mode active? (in development)

Returns `TRUE` when phsshiny's developer-facing diagnostics should fire.
Resolution: explicit option wins, otherwise the `PHSSHINY_DEV_MODE`
environment variable (`"1"` / `"TRUE"` / `"yes"` count as on, `"0"` /
`"FALSE"` / `"no"` as off), otherwise
[`interactive()`](https://rdrr.io/r/base/interactive.html).

## Usage

``` r
phs_dev_mode()
```

## Value

Logical scalar.

## See also

[`phs_dev_mode_set()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_mode_set.md)

Other dev:
[`phs_dev_mode_set()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_mode_set.md)
