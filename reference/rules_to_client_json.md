# Serialise rules to JSON for client-side validation

Converts a list of validation rules to a JSON string for the
`data-rules` attribute on form field wrappers. Only includes rules the
browser can check on its own, so `custom` rules and any rule carrying a
`when` condition are left to the server.

## Usage

``` r
rules_to_client_json(rules)
```

## Arguments

- rules:

  List of `phs_form_rule` objects, or `NULL`.

## Value

A JSON string, or `NULL` if no client-checkable rules exist.
