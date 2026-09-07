# Build DT options for PHS data tables

Constructs a consistent set of DT/DataTables options used by both
`materialise.phs_table` and the data tab in `materialise.phs_chart`.
Centralises language strings, DOM structure logic, and pagination
decisions.

## Usage

``` r
build_dt_options(data, page_length = 10L, searchable = FALSE)
```

## Arguments

- data:

  A data frame. Used to determine if pagination is needed.

- page_length:

  Integer. Number of rows per page (default 10).

- searchable:

  Logical. Whether to include a search/filter box (default FALSE).

## Value

A named list of DT options suitable for `DT::datatable(options = ...)`.
