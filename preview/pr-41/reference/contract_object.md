# The contract a declaration carries, as an object

A declaration holds its contract either as an object or as a path to a
contract file, and a file origin with no contract given holds the path a
contract would sit at beside the data. That last case is a dataset with
no contract rather than a fault, so a path that names no file resolves
to nothing to check.

## Usage

``` r
contract_object(declaration)
```

## Arguments

- declaration:

  A `phs_data` object.

## Value

A
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
object, or `NULL` when the declaration has no contract to check against.
