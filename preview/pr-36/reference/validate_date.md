# Validate a date value

Validate a date value

## Usage

``` r
validate_date(x, arg_name, allow_null = FALSE, allow_string = TRUE)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- allow_null:

  Logical. If TRUE, NULL values are allowed. Default: FALSE.

- allow_string:

  Logical. If TRUE, character strings are converted to dates. Default:
  TRUE.

## Value

The validated value invisibly, or throws an error.
