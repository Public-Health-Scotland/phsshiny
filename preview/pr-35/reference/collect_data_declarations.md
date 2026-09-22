# Collect every declaration the pages hold

Walks the page tree and gathers the
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
object held by each component that shows data. Every container keeps its
contents under `children`, so one recursion reaches every leaf. A
component given a plain data frame or a function holds no declaration
and contributes nothing.

## Usage

``` r
collect_data_declarations(pages)
```

## Arguments

- pages:

  A list of page or topic descriptors.

## Value

A named list of `phs_data` objects keyed by id, first occurrence first.
