# Generate a URL route path from a title (in development)

Slugifies a title into the \*\*URL-facing\*\* route path. Scoped pages
join with `"/"` so the address bar shows a hierarchical path
(`/#/topic/page`). This is the presentation counterpart to
[`generate_nav_id()`](https://public-health-scotland.github.io/phsshiny/reference/generate_nav_id.md):
the id is what the DOM and Shiny see, the route is what the user sees.
The route registry maps one to the other (see `R/build_app_core.R`).

## Usage

``` r
generate_route_path(title, parent = NULL)
```

## Arguments

- title:

  Character. The human-readable title to slugify.

- parent:

  Character or `NULL`. Parent route for hierarchy. When provided, the
  result is `"parent/slug"`.

## Value

Character string, e.g. `"vaccination-uptake"` or
`"vaccination-uptake/flu"`.

## See also

[`generate_nav_id()`](https://public-health-scotland.github.io/phsshiny/reference/generate_nav_id.md)
