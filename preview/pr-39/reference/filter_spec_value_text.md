# Write a filter spec's value as caption text

Turns the value a filter was applied with into the text a caption shows.
Exhaustive, with no truncation. Range and date values are joined with an
en-dash, and a list of values is sorted alphabetically so the same
selection always reads the same way.

## Usage

``` r
filter_spec_value_text(spec, desc = NULL)
```

## Arguments

- spec:

  The filter spec recorded against an outcome, or `NULL` when the filter
  was not restricting rows.

- desc:

  The descriptor that declared the filter, or `NULL`. Read only for a
  scoped filter's "all levels" wording.

## Value

A single string, or `NULL` when there is no spec.
