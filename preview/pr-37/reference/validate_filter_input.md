# Accept a browser-sent value only if the descriptor could have produced it

Values arrive from the browser and are not trusted. An S3 method per
filter class checks the value against what its descriptor declared: a
select keeps only declared choices, a range or date range is coerced to
its type and clamped to its bounds, a scoped filter keeps a known level
and known values. A cleared range side (`NA`) is kept, because the
callers already treat it as no filter.
[`phs_filter_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_custom.md)
values pass through, since that filter's author owns `filter_func`.
Anything rejected is reported through
[`dev_inform()`](https://code.publichealthscotland.scot/phsshiny/reference/dev_inform.md)
and becomes no selection, and a filter class with no registered method
is itself treated as a rejection rather than failing open.

## Usage

``` r
validate_filter_input(filter, val)
```

## Arguments

- filter:

  A filter descriptor.

- val:

  The raw value read from the inputs.

## Value

The cleaned value, or `NULL` for no selection.
