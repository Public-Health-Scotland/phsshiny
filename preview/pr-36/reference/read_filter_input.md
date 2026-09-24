# Read a filter's current value from the inputs, validated

Reads the raw value the browser sent for `filter` and passes it through
[`validate_filter_input()`](https://code.publichealthscotland.scot/phsshiny/reference/validate_filter_input.md),
so nothing downstream ever sees a value the descriptor could not have
produced.

## Usage

``` r
read_filter_input(input, filter)
```

## Arguments

- input:

  The module's `input` object.

- filter:

  A filter descriptor.

## Value

The cleaned value, or `NULL` for no selection.
