# Read a specific app release (in development)

Read a specific app release (in development)

## Usage

``` r
phs_read_app_release(version, path = NULL)
```

## Arguments

- version:

  Character. Semantic version string (e.g. `"1.2.0"`). Must be unique
  within the file - re-recording the same version raises an error so
  deployment scripts don't silently lose audit data.

- path:

  Character or `NULL`. Optional explicit path to the YAML file -
  typically only used in tests. When `NULL` (the normal case) the
  conventional location `meta/phs-app-history.yml` relative to the
  working directory is used. `getOption("phsshiny.app_history_file")`
  also takes precedence over the convention when set.

## Value

Named list (the entry) or `NULL` when not found.

## See also

Other state:
[`phs_create_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_app_release.md),
[`phs_create_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_data_release.md),
[`phs_read_app_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_history.md),
[`phs_read_data_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_history.md),
[`phs_read_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_release.md)
