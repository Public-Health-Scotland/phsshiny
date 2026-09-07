# Serialise rules to JSON for client-side validation

Converts a list of validation rules to a JSON string for the
`data-rules` attribute on form field wrappers. Only includes rules that
can be checked client-side (excludes `custom` and rules with `when`
conditions).

## Usage

``` r
rules_to_client_json(rules)
```

## Arguments

- rules:

  List of `phs_form_rule` objects, or `NULL`.

## Value

A JSON string, or `NULL` if no client-checkable rules exist.
