# Resolve the "current" data release

The header meta-strip and any consumer code asking "what data is showing
right now?" reads the latest entry whose `date` is on or before `today`.
Future-dated entries are ignored, they may represent planned releases
that haven't happened yet.

## Usage

``` r
resolve_current_data_release(history, today = Sys.Date())
```

## Arguments

- history:

  List of data-release entries (newest first), e.g. the output of
  [`phs_read_data_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_history.md).

- today:

  Date. Defaults to
  [`Sys.Date()`](https://rdrr.io/r/base/Sys.time.html), passable for
  testing.

## Value

The matching entry list, or `NULL` when no entry is on-or-before
`today`.
