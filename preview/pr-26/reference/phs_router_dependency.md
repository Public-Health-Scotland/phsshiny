# htmlDependency for Router JS (in development)

Returns the router script dependency. When a `registry` is supplied it
is serialised to JSON and embedded as an inline
`<script type="application/json" id="phs-route-registry">` in the page
head, where the router reads it at init. The registry maps each id-safe
`page_id` to its URL route, so the router translates between the two by
lookup rather than string manipulation.

## Usage

``` r
phs_router_dependency(registry = NULL)
```

## Arguments

- registry:

  Named list mapping `page_id` to route path, or `NULL` (no registry
  emitted).

## Value

An
[`htmltools::htmlDependency`](https://rstudio.github.io/htmltools/reference/htmlDependency.html)
for the router script.
