# Apply a set of filters and record what happened to each

The single apply loop shared by
[`apply_page_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_page_filters.md)
and
[`apply_component_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_component_filters.md).
Returns the filtered data alongside a per-filter outcome record, so the
user-facing disclosure is derived from what actually happened rather
than re-deriving its own answer from a second pass over the data.

Three outcomes, deliberately distinct:

- `applied`:

  The filter narrowed the rows.

- `skipped`:

  The column is absent from this dataset. Data is returned unfiltered.
  This is intentional - filters match across datasets by column name,
  and a dataset lacking the column is simply not narrowed by that
  filter.

- `failed`:

  Reading the filter or applying it threw. Data is returned unfiltered,
  but this is a bug rather than a design, so it is disclosed differently
  and reported through
  [`dev_inform()`](https://code.publichealthscotland.scot/phsshiny/reference/dev_inform.md).

## Usage

``` r
apply_filter_set(df, session, key_map)
```

## Arguments

- df:

  Data frame to filter.

- session:

  Shiny session (or a list with a `userData` member).

- key_map:

  Named character vector of `id -> userData key`, as returned by
  [`find_filter_keys()`](https://code.publichealthscotland.scot/phsshiny/reference/find_filter_keys.md).

## Value

`list(data = <data.frame>, outcomes = <list>)`. Each outcome is
`list(id, spec, outcome, reason)`.
