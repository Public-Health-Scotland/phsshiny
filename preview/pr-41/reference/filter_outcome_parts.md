# Name an outcome's filter and state its value

The single lookup behind every caption. Falls back to the bare filter id
when no descriptor declares a label.

## Usage

``` r
filter_outcome_parts(outcome, desc_map)
```

## Arguments

- outcome:

  One entry of the outcome record, as
  [`apply_filter_set()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_filter_set.md)
  builds it.

- desc_map:

  Named list of descriptors from
  [`build_filter_descriptor_map()`](https://code.publichealthscotland.scot/phsshiny/reference/build_filter_descriptor_map.md).

## Value

`list(label, value_text)`. `value_text` is `NULL` when the outcome
carries no spec.
