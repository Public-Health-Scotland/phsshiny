# Validate a URL input

Validate a URL input

## Usage

``` r
validate_url(
  x,
  arg_name,
  allow_null = FALSE,
  protocols = c("http", "https"),
  require_protocol = TRUE
)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- allow_null:

  Logical. If TRUE, NULL values are allowed Default: FALSE.

- protocols:

  Character vector. Allowed URL protocols. Default:
  `c("http", "https")`.

- require_protocol:

  Logical. If TRUE, protocol is required. If FALSE, protocol-relative
  URLs (//example.com) are allowed Default: TRUE.

## Value

The validated value invisibly, or throws an error.
