# Does any page in the application render a filter sidebar?

Walks the page tree, following the same route into a topic's children as
[`collect_data_declarations()`](https://code.publichealthscotland.scot/phsshiny/reference/collect_data_declarations.md)
does into a component's, and decides for each `phs_page` /
`phs_dashboard` whether it would end up with a filter sidebar. This
mirrors the smart-default rule `resolve_page_controls()`
(`R/materialise_layout.R`) applies at materialise time: an explicit
`phs_control_panel` always renders one, a page left at the default
renders one only when the app declares `global_controls`, and a page
that opts out with `controls = FALSE` never does.
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
uses the answer to decide whether the navbar carries a Filters control
at all - one walk answers it for every page rather than each page
deciding for itself after the fact.

## Usage

``` r
app_has_filters(pages, global_controls)
```

## Arguments

- pages:

  A list of page or topic descriptors.

- global_controls:

  The app's `global_controls` argument, or `NULL`.

## Value

`TRUE` if at least one page would render a sidebar.
