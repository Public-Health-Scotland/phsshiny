# Generate a navigation ID from a title (in development)

Slugifies a title into a deterministic, \*\*id-safe\*\* identifier
suitable for [`shiny::NS()`](https://rdrr.io/pkg/shiny/man/NS.html)
namespaces, DOM element ids and `bslib::nav_panel(value = )`. When
scoped under a parent the join uses `"__"` (double underscore), which a
slug can never contain, so the result is unambiguous and free of the
`"/"` that is illegal in CSS selectors and Shiny output ids. The
matching pretty URL is produced separately by
[`generate_route_path()`](https://public-health-scotland.github.io/phsshiny/reference/generate_route_path.md).

## Usage

``` r
generate_nav_id(title, parent = NULL)
```

## Arguments

- title:

  Character. The human-readable title to slugify.

- parent:

  Character or `NULL`. Parent id for hierarchy. When provided, the
  result is `"parent__slug"`.

## Value

Character string, e.g. `"vaccination-uptake"` or
`"vaccination-uptake__flu"`.

## See also

[`generate_route_path()`](https://public-health-scotland.github.io/phsshiny/reference/generate_route_path.md)

## Examples

``` r
if (FALSE) { # \dontrun{
generate_nav_id("Vaccination Uptake")
# "vaccination-uptake"

generate_nav_id("Flu", parent = "vaccination-uptake")
# "vaccination-uptake__flu"
} # }
```
