# Build a materialise result

The single constructor for what a
[`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
method returns. Most descriptors produce a `ui` and an optional
`server`. A descriptor that becomes a navigable page also carries its
`page_id` and `route`, which
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
uses to build the route registry for the client-side router.

Going through this constructor means the contract is declared in one
place rather than inferred from what each method happens to return, and
the two page-only fields are visibly optional rather than a shape some
callers know about and others do not.

## Usage

``` r
materialised(
  ui,
  server = NULL,
  page_id = NULL,
  route = NULL,
  child_pages = NULL
)
```

## Arguments

- ui:

  A Shiny UI element.

- server:

  A `function(input, output, session)`, or `NULL`.

- page_id:

  Character or `NULL`. The id-safe page identifier, for page-like
  descriptors only.

- route:

  Character or `NULL`. The URL route for the page. Defaults to `page_id`
  when a `page_id` is given without one.

- child_pages:

  List or `NULL`. A topic returns its already materialised child pages
  here, because each child has to be wrapped in its own module using its
  own page id rather than the topic's.

## Value

A list with `ui` and `server`, plus `page_id` and `route` when `page_id`
is supplied, and `child_pages` for a topic.
