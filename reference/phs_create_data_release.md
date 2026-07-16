# Record a data release (in development)

Appends an entry to `phs-data-history.yml`. Each entry records a data
refresh: the refresh date, the period the data covers, the next planned
update, source references and free-text notes. The file drives the
about-data "Update history" table and the publication header's
meta-strip (publication date / period covered / next update). The
meta-strip resolves to the latest entry whose date is on or before
today.

## Usage

``` r
phs_create_data_release(
  date = Sys.Date(),
  period_covered = NULL,
  next_update = NULL,
  sources = NULL,
  notes = NULL,
  path = NULL
)
```

## Arguments

- date:

  Date or character coerced via `as.Date`. Defaults to today. Must be
  unique within the file.

- period_covered:

  Character or `NULL`. Free-text label ("Q4 2025", "2024-25", ...).

- next_update:

  Date or character coerced via `as.Date`, or `NULL`. Planned date of
  the next data refresh.

- sources:

  Character vector or `NULL`. Source identifiers ("SMR01", "NRS
  Population Estimates", ...). Forms the join key with future per-source
  files (data quality, methodology) once those land.

- notes:

  Character or `NULL`. One-line note (e.g. `"Provisional figures."`).

- path:

  Character or `NULL`. Optional explicit path - typically only used in
  tests. When `NULL` (the normal case) the conventional location
  `meta/phs-data-history.yml` relative to the working directory is used.
  `getOption("phsshiny.data_history_file")` also takes precedence over
  the convention when set.

## Value

Invisible list of all data-release entries (newest first).

## See also

[`phs_read_data_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_history.md),
[`phs_create_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_app_release.md).

Other state:
[`phs_create_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_create_app_release.md),
[`phs_read_app_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_history.md),
[`phs_read_app_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_release.md),
[`phs_read_data_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_history.md),
[`phs_read_data_release()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_release.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_create_data_release(
  date           = "2026-03-14",
  period_covered = "Q4 2025",
  next_update    = "2026-06-13",
  sources        = c("SMR01", "NRS Population Estimates"),
  notes          = "Provisional figures."
)
} # }
```
