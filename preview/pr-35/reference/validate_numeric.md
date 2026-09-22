# Validate that a value is numeric within range

Validate that a value is numeric within range

## Usage

``` r
validate_numeric(
  x,
  arg_name,
  min = NULL,
  max = NULL,
  allow_null = FALSE,
  allow_na = FALSE
)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- min:

  Numeric or NULL. Minimum allowed value. Default: NULL (no min).

- max:

  Numeric or NULL. Maximum allowed value. Default: NULL (no max).

- allow_null:

  Logical. If TRUE, NULL values are allowed. Default: FALSE.

- allow_na:

  Logical. If TRUE, NA values are allowed. Default: FALSE.

## Value

The validated value invisibly, or throws an error.
