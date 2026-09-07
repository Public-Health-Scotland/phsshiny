# Build the page-id to route registry (in development)

Flattens materialised page results into a named list mapping each
navigable `page_id` to its URL route. Topics (which return `child_pages`
and are not themselves navigation targets) are recursed into, not
registered. Pages without an explicit route fall back to their
`page_id`.

## Usage

``` r
build_route_registry(results)
```

## Arguments

- results:

  A list of materialised page results.

## Value

Named list, `page_id -> route`.
