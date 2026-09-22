# Columns a filter spec needs but the data does not have

Single source of truth for "can this filter be applied to this data
frame?". Returns the required columns that are absent, so a caller can
classify the filter as `skipped` before attempting it rather than
discovering the problem by catching an error.

An absent column is a deliberate no-op, not a failure: filters match
across datasets by column name, and a dataset that lacks the column is
simply not narrowed by that filter. See
[`vignette("filters-and-interactivity", package = "phsshiny")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md).

## Usage

``` r
filter_missing_columns(df, filter_spec)
```

## Arguments

- df:

  Data frame the filter would be applied to.

- filter_spec:

  List as produced by
  [`build_filter_spec()`](https://code.publichealthscotland.scot/phsshiny/reference/build_filter_spec.md).

## Value

Character vector of absent column names, or `character(0)` when nothing
is missing or the spec imposes no column requirement. A spec with no
column for a column-based operator is malformed rather than skippable,
so it returns `character(0)` and surfaces as a failure when applied.
