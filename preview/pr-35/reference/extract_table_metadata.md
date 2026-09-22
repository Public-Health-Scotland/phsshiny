# Extract table metadata from a page hierarchy

Recursively traverses the page/section tree to find all `phs_table`
descriptors that have non-NULL metadata.

## Usage

``` r
extract_table_metadata(pages)
```

## Arguments

- pages:

  List of `phs_page` descriptors.

## Value

A list of lists, each with `caption` and `metadata`.
