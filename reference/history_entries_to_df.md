# Convert a list of state-file entries into a display data frame

Pure helper. Maps each entry's fields onto the columns named in
`columns`, with two normalisations: missing fields become
`NA_character_` (so the data frame has a consistent shape) and
vector-valued fields (e.g. `sources`) join with "; " for human display.
The result is a data frame in the same row order as `entries` (which the
framework already sorts newest-first).

## Usage

``` r
history_entries_to_df(entries, columns)
```

## Arguments

- entries:

  List of state-file entries (e.g. from
  [`phs_read_app_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_history.md)).

- columns:

  Named list. Names are field names in `entries`; values are display
  labels for the resulting data frame.

## Value

A data frame with one row per entry. Empty entries argument returns a
0-row data frame with the right columns so downstream \`phs_table()\`
callers don't need to special-case empty.
