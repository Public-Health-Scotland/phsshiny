# Write the disclosure for a filter that did not narrow the data

Covers both non-applied outcomes. A `skipped` filter states the reason
recorded for it, a `failed` one says it could not be applied. Shared so
a table and a KPI reading the same outcome say the same thing.

## Usage

``` r
filter_not_applied_text(outcome, label)
```

## Arguments

- outcome:

  One entry of the outcome record.

- label:

  The filter's human label, from
  [`filter_outcome_parts()`](https://code.publichealthscotland.scot/phsshiny/reference/filter_outcome_parts.md).

## Value

A single string.
