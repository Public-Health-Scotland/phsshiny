# Count what an application's pages are made of

Walks the page tree once and counts the data components it holds, how
many hold a declaration rather than a bare frame or function, and how
many are custom components the framework cannot describe. The gate
reports these so an application's position in the data layer is a
readout rather than something to work out by hand.

The walk follows the same rule as
[`collect_data_declarations()`](https://code.publichealthscotland.scot/phsshiny/reference/collect_data_declarations.md),
so the two agree about which nodes are leaves and neither can count
something the other cannot see.

## Usage

``` r
summarise_app_data(pages, registry)
```

## Arguments

- pages:

  A list of page descriptors.

- registry:

  The registry
  [`collect_data_declarations()`](https://code.publichealthscotland.scot/phsshiny/reference/collect_data_declarations.md)
  returned for the same pages.

## Value

A named list of counts, including `downloads`, the tables and charts
that offer the download dialog.
