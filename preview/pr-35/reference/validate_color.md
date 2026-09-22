# Validate a colour value

Validate a colour value

## Usage

``` r
validate_color(x, arg_name, allow_null = FALSE, allow_named = TRUE)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- allow_null:

  Logical. If TRUE, NULL values are allowed. Default: FALSE.

- allow_named:

  Logical. If TRUE, named colours (e.g., "red") are allowed. Default:
  TRUE.

## Value

The validated value invisibly, or throws an error.
