# Apply Component-Level Filters to Data

Applies filters from a component's own inline panel (scope =
"component"). These filters are stored with a `{component_id}_filter_*`
key prefix in `session$userData`, keeping them isolated from page-level
filters. Called after
[`apply_page_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_page_filters.md)
so component filters compose with (rather than replace) the page-level
filter results.

## Usage

``` r
apply_component_filters(df, session, component_id)
```

## Arguments

- df:

  Data frame to filter.

- session:

  Shiny session object.

- component_id:

  Character. The component's unique ID (e.g. `"comp_p1s1t1"`), used as
  the key prefix.

## Value

`list(data = <data.frame>, outcomes = <list>)`. See
[`apply_filter_set()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_filter_set.md)
for the outcome shape.
