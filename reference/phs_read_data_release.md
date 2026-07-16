# Read a specific data release (in development)

Read a specific data release (in development)

## Usage

``` r
phs_read_data_release(date, path = NULL)
```

## Arguments

- date:

  Date or character coerced via `as.Date`. Defaults to today. Must be
  unique within the file.

- path:

  Character or `NULL`. Optional explicit path - typically only used in
  tests. When `NULL` (the normal case) the conventional location
  `meta/phs-data-history.yml` relative to the working directory is used.
  `getOption("phsshiny.data_history_file")` also takes precedence over
  the convention when set.

## Value

Named list (the entry) or `NULL` when not found.

## See also

Other state:
[`phs_create_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_app_release.md),
[`phs_create_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_data_release.md),
[`phs_read_app_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_history.md),
[`phs_read_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_release.md),
[`phs_read_data_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_history.md)
