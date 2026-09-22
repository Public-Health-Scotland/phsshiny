# Resolve a switch's value to one of its declared choices

The browser can send any string. A value that is not one of the switch's
choices resolves to the declared default, so downstream comparisons
always meet a known value.

## Usage

``` r
resolve_switch_value(x, raw)
```

## Arguments

- x:

  A `phs_switch` descriptor.

- raw:

  The raw value read from the input.

## Value

One of `x$choices`, or `x$selected` when `raw` is not a value the switch
declares.
