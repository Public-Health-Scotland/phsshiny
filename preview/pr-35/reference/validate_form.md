# Validate all form fields and cross-field rules

Validate all form fields and cross-field rules

## Usage

``` r
validate_form(values, children, cross_field_rules = NULL)
```

## Arguments

- values:

  Named list of all form values.

- children:

  List of form descriptors.

- cross_field_rules:

  List of cross-field validation functions or NULL.

## Value

Named list of errors (field_id -\> message). Empty list if valid.
