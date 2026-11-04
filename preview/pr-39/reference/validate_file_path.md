# Validate a file path

Validate a file path

## Usage

``` r
validate_file_path(
  x,
  arg_name,
  must_exist = TRUE,
  allow_null = FALSE,
  extensions = NULL
)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- must_exist:

  Logical. If TRUE, the file must exist. Default: TRUE.

- allow_null:

  Logical. If TRUE, NULL values are allowed. Default: FALSE.

- extensions:

  Character vector. Allowed file extensions (e.g., c("yml", "yaml")).
  Default: NULL (any extension).

## Value

The validated value invisibly, or throws an error.
