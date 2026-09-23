# The filter sidebar

The filter sidebar

## Usage

``` r
build_filter_sidebar(ns, groups, footer, announcer)
```

## Arguments

- ns:

  Namespace function of the page.

- groups:

  List of fieldsets from
  [`build_filter_group()`](https://code.publichealthscotland.scot/phsshiny/reference/build_filter_group.md).

- footer:

  Tag from
  [`build_filter_footer()`](https://code.publichealthscotland.scot/phsshiny/reference/build_filter_footer.md).

- announcer:

  The live region tag that announces filter changes.

## Value

An `<aside>` tag with the sidebar script attached.
