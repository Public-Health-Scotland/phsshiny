# Read the app release history (in development)

Read the app release history (in development)

## Usage

``` r
phs_read_app_history(path = NULL)
```

## Arguments

- path:

  Character or `NULL`. Optional explicit path to the YAML file -
  typically only used in tests. When `NULL` (the normal case) the
  conventional location `meta/phs-app-history.yml` relative to the
  working directory is used. `getOption("phsshiny.app_history_file")`
  also takes precedence over the convention when set.

## Value

List of release entries (newest first). Empty list when no file is
present.

## See also

Other state:
[`phs_create_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_app_release.md),
[`phs_create_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_data_release.md),
[`phs_read_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_release.md),
[`phs_read_data_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_history.md),
[`phs_read_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_release.md)
