# Record a new app release (in development)

Appends an entry to `phs-app-history.yml`. Each entry records a code /
version release: the version string, the release date, and an optional
`notes` field. The file is rendered in reverse- chronological order on
the about-app page's "Release history" section.

## Usage

``` r
phs_create_app_release(version, date = Sys.Date(), notes = NULL, path = NULL)
```

## Arguments

- version:

  Character. Semantic version string (e.g. `"1.2.0"`). Must be unique
  within the file - re-recording the same version raises an error so
  deployment scripts don't silently lose audit data.

- date:

  Date or character coerced via `as.Date`. Defaults to today.

- notes:

  Character or `NULL`. One-line release note.

- path:

  Character or `NULL`. Optional explicit path to the YAML file -
  typically only used in tests. When `NULL` (the normal case) the
  conventional location `meta/phs-app-history.yml` relative to the
  working directory is used. `getOption("phsshiny.app_history_file")`
  also takes precedence over the convention when set.

## Value

Invisible list of all release entries (newest first).

## See also

[`phs_read_app_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_history.md),
[`phs_create_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_data_release.md).

Other state:
[`phs_create_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_data_release.md),
[`phs_read_app_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_history.md),
[`phs_read_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_release.md),
[`phs_read_data_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_history.md),
[`phs_read_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_release.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_create_app_release(
  version = "1.2.0",
  date    = "2026-03-14",
  notes   = "Adds breakdown by HSCP."
)
} # }
```
