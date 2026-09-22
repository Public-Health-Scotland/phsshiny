# Validate an HTML ID

Validate an HTML ID

## Usage

``` r
validate_html_id(x, arg_name, allow_null = FALSE)
```

## Arguments

- x:

  Value to validate.

- arg_name:

  Character string. Name of the argument for error messages.

- allow_null:

  Logical. If TRUE, NULL values are allowed Default: FALSE.

## Value

The validated value invisibly, or throws an error.

## Details

HTML5 IDs must:

- Contain at least one character

- Not contain any space characters

- Be unique within the document (not checked by this function)

For broader compatibility, this validator also enforces:

- Start with a letter

- Contain only letters, digits, underscores, hyphens, and colons
