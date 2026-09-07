# Generate an "About the statistics" page

Creates a `phs_page` descriptor containing information about the
statistical methodology used in the publication.

## Usage

``` r
about_statistics_page(metadata = list())
```

## Arguments

- metadata:

  Named list. App-level metadata. Uses `statistics_description` field.

## Value

A `phs_page` descriptor with `id = "statistics"`, or `NULL` if no
statistics description exists.
