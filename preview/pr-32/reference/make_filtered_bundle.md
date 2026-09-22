# Create a filtered data + outcomes reactive

The single computation behind both the data a component renders and the
disclosure it shows. Returning them together guarantees they cannot
disagree, because the caption reports what the apply step actually did
rather than re-deriving its own answer from a second pass over the data.

Within a session, one bundle is built per data object, page and
component scope, and handed to every component that asks for the same
one. Two components showing one dataset on one page therefore run the
filter pass once between them rather than once each.

## Usage

``` r
make_filtered_bundle(data, filters, context)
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

A function that, given `session`, returns a reactive yielding
`list(data = <data.frame>, outcomes = <list>)`.
