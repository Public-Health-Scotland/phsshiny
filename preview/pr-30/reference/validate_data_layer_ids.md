# Refuse two different declarations that share an id

The same declaration object held by several components is one dataset.
Two distinct objects with one id would make sharing return the wrong
data, so that is an error naming the id. Empty ids cannot occur, because
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
refuses them at construction.

## Usage

``` r
validate_data_layer_ids(declarations)
```

## Arguments

- declarations:

  A list of `phs_data` objects.

## Value

`declarations`, invisibly.
