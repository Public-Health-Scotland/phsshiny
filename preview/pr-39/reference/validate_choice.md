# Validate that a value is one of allowed choices

Validate that a value is one of allowed choices

## Usage

``` r
validate_choice(x, arg_name, choices, allow_null = FALSE)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- choices:

  Character vector. Allowed values.

- allow_null:

  Logical. If TRUE, NULL values are allowed. Default: FALSE.

## Value

The validated value invisibly, or throws an error.
