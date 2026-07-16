# Create a Filtered Data Reactive

Factory function that creates a Shiny reactive for filtered data. Used
by
[`materialise.phs_table()`](https://public-health-scotland.github.io/phsshiny/reference/materialise.md),
[`materialise.phs_chart()`](https://public-health-scotland.github.io/phsshiny/reference/materialise.md),
and
[`materialise.phs_kpi()`](https://public-health-scotland.github.io/phsshiny/reference/materialise.md)
to avoid code duplication.

Applies filters in order: page/global filters first (controlled by the
`filters` argument), then component-level filters from the component's
own inline panel (when `context$component_id` is set).

## Usage

``` r
make_filtered_reactive(data, filters, context)
```

## Arguments

- data:

  Data frame or function returning a data frame.

- filters:

  `"all"` (apply all page filters), `NULL` (disable filtering), or
  character vector of specific filter IDs.

- context:

  Materialisation context containing `page_id` and optionally
  `component_id` (set when the component has an inline panel).

## Value

A function that, when called inside a Shiny server with `session`
available, returns a reactive expression yielding the filtered data
frame.
