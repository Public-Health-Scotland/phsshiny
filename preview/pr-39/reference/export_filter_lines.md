# Filter lines for an export

Reads the same outcome record the "Filtered by" caption reads, so a file
and the card it came from describe the filtering the same way.

## Usage

``` r
export_filter_lines(outcomes, desc_map)
```

## Arguments

- outcomes:

  List of outcomes from
  [`apply_filter_set()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_filter_set.md).

- desc_map:

  Named list from
  [`build_filter_descriptor_map()`](https://code.publichealthscotland.scot/phsshiny/reference/build_filter_descriptor_map.md).

## Value

Character vector, one line per filter.
