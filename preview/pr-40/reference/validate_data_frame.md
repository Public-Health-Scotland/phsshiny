# Validate a data frame

Validate a data frame

## Usage

``` r
validate_data_frame(
  x,
  arg_name,
  required_cols = NULL,
  allow_null = FALSE,
  min_rows = 0
)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- required_cols:

  Character vector. Column names that must be present. Default: NULL (no
  required columns).

- allow_null:

  Logical. If TRUE, NULL values are allowed. Default: FALSE.

- min_rows:

  Numeric. Minimum number of rows required. Default: 0.

## Value

The validated value invisibly, or throws an error.
