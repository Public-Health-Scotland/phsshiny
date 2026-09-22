# Validate the data argument of a data component

The single place that decides what the `data` argument of a data
component may be. A data frame, a function returning a data frame for
reactive data, or a
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
declaration. A new accepted shape is added here rather than in every
component constructor.

A character value is refused with its own message, because the name of a
declaration is a plausible mistake and the fix is to pass the
declaration object.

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
