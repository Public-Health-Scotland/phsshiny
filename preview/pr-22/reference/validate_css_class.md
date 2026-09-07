# Validate a CSS class

Validate a CSS class

## Usage

``` r
validate_css_class(x, arg_name, allow_null = FALSE, allow_empty = TRUE)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- allow_null:

  Logical. If TRUE, NULL values are allowed Default: FALSE.

- allow_empty:

  Logical. If TRUE, empty strings are accepted. Default: TRUE.

## Value

The validated value invisibly, or throws an error.
