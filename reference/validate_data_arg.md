# Validate the data argument of a data component

The single place that decides what the `data` argument of a data
component may be. This current expects a data frame, or a function
returning a data frame for reactive data. This is likely going to
expand, so a new accepted shape is added here rather than in every
component constructor.

## Usage

``` r
validate_data_arg(data, arg_name = "data", required = FALSE)
```

## Arguments

- data:

  The value passed as `data`.

- arg_name:

  Character. Argument name for the error message.

- required:

  Logical. When `TRUE`, `NULL` is rejected. When `FALSE`, `NULL` passes
  (the component has opted out of data).

## Value

Invisibly `data`.
