# Validate a list of `phs_form_rule` descriptors

Ensures the `rules` parameter accepted by every input primitive is
either `NULL` or a list whose elements were produced by
[`required()`](https://code.publichealthscotland.scot/phsshiny/reference/required.md),
[`max_length()`](https://code.publichealthscotland.scot/phsshiny/reference/max_length.md)
etc.

## Usage

``` r
validate_rules(rules, arg_name = "rules")
```

## Arguments

- rules:

  Value to validate.

- arg_name:

  Character. Argument name for error messages.

## Value

Invisible NULL.
