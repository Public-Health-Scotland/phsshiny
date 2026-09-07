# Generate an accessibility statement page

Creates a `phs_page` descriptor containing the accessibility statement.
Content is read from a Markdown template in `inst/templates/` with
placeholder substitution, or generated from defaults.

## Usage

``` r
compliance_accessibility_page(config = NULL, metadata = list())
```

## Arguments

- config:

  List or `NULL`. App configuration.

- metadata:

  Named list. App metadata (title, contact, etc.).

## Value

A `phs_page` descriptor.
