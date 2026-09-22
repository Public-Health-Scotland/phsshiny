# Apply Page Filters to Data

Applies all active filters to a dataframe in scope order: global filters
first, then page-level filters (AND logic). Used internally by
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
and
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
to automatically filter data based on filter state.

## Usage

``` r
apply_page_filters(df, session, filters = NULL, page_id = NULL)
```

## Arguments

- df:

  Data frame to filter.

- session:

  Shiny session object.

- filters:

  Character vector of filter IDs to apply, or `NULL` to apply all
  filters. Default: `NULL` (all filters).

- page_id:

  Character. The page ID to scope filter reads. If `NULL`, uses global
  filter scope. Default: `NULL`.

## Value

`list(data = <data.frame>, outcomes = <list>)`. See
[`apply_filter_set()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_filter_set.md)
for the outcome shape.
