# Create a filtered data reactive

Data-only view over
[`make_filtered_bundle()`](https://code.publichealthscotland.scot/phsshiny/reference/make_filtered_bundle.md).
This is the shape
[`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md)
returns to app authors, so it yields a data frame and nothing else.

## Usage

``` r
make_filtered_reactive(data, filters, context)
```

## Arguments

- data:

  Data frame, a zero-argument function returning one, or a
  [`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
  declaration.

- filters:

  `"all"`, a character vector of filter ids, or `NULL` to opt out of
  page filters entirely.

- context:

  List. May carry `page_id` and `component_id`, both resolved once by
  the caller before this function runs (see
  [`build_data_component_server()`](https://code.publichealthscotland.scot/phsshiny/reference/build_data_component_server.md)
  for why the same page id must hold for every reactive fire). A `NULL`
  `page_id` does not mean "use whichever page is current" - it makes
  [`find_filter_keys()`](https://code.publichealthscotland.scot/phsshiny/reference/find_filter_keys.md)
  skip page scope entirely, so only global-scoped filters are matched.

## Value

A function that, given `session`, returns a reactive yielding the
filtered data frame.
