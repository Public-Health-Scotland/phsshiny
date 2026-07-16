# Validate that a value is a non-empty string

Validate that a value is a non-empty string

## Usage

``` r
validate_string(x, arg_name, allow_null = FALSE, allow_empty = FALSE)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- allow_null:

  Logical. If TRUE, NULL values are allowed. Default: FALSE.

- allow_empty:

  Logical. If TRUE, empty strings are allowed. Default: FALSE.

## Value

The validated value invisibly, or throws an error.

## Examples

``` r
if (FALSE) { # \dontrun{
validate_string("hello", "title")
validate_string(NULL, "title", allow_null = TRUE)
} # }
```
