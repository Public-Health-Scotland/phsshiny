# Validate a single field value against its rules

Validate a single field value against its rules

## Usage

``` r
validate_single_field(field_id, value, rules, all_values)
```

## Arguments

- field_id:

  Character. The field identifier (for error mapping).

- value:

  The current field value.

- rules:

  List of `phs_form_rule` objects.

- all_values:

  Named list of all form field values.

## Value

`NULL` if valid, or a character error message string.
