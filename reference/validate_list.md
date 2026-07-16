# Validate that a value is a list

Validate that a value is a list

## Usage

``` r
validate_list(x, arg_name, allow_null = FALSE, required_names = NULL)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- allow_null:

  Logical. If TRUE, NULL values are allowed. Default: FALSE.

- required_names:

  Character vector. Names that must be present in list. Default: NULL
  (no required names).

## Value

The validated value invisibly, or throws an error.
