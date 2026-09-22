# Normalise a declarative rules list into rule objects

Turns the named list written on an input's `rules` argument into a list
of `phs_form_rule` objects for the validation engine. Accepts the short
form (`min_length = 3`) and the long form
(`min_length = list(value = 3, message = "Too short")`) for every rule.

Called by each input constructor, so an invalid rule is reported when
the descriptor is written rather than when the form runs.

## Usage

``` r
build_rules(rules, arg_name = "rules")
```

## Arguments

- rules:

  Named list, or `NULL`.

- arg_name:

  Character. Argument name used in error messages.

## Value

A list of `phs_form_rule` objects, or `NULL` when there are none.
