# Create a control / filter panel descriptor

Creates a control panel containing any mix of data-filter inputs
([`phs_filter_select`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_tree`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md),
[`phs_filter_range`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_custom`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_custom.md))
and view-mode switches
([`phs_switch`](https://code.publichealthscotland.scot/phsshiny/reference/phs_switch.md)).
Where it renders depends on what it is attached to. On
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md)/[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
it joins the page's filter sidebar, in a labelled group alongside any
other scope the page carries. On a single
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
/
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
/
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
it renders as a toolbar in that component's own card.

When filters are present they automatically apply to all data-displaying
components (tables, charts, KPIs) unless a component opts out via its
`filters` parameter. Mandatory captions on every component disclose
which filters are active, grouped by the scope each one came from.

## Usage

``` r
phs_control_panel(
  ...,
  items = NULL,
  mode = "instant",
  global_controls = TRUE,
  title = NULL,
  id = NULL
)
```

## Arguments

- ...:

  Any mix of
  [`phs_filter_select`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md),
  [`phs_filter_select_tree`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md),
  [`phs_filter_range`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md),
  [`phs_filter_range_date`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range_date.md),
  [`phs_filter_custom`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_custom.md),
  and
  [`phs_switch`](https://code.publichealthscotland.scot/phsshiny/reference/phs_switch.md)
  descriptors. Alternatively, pass a list via the `filters` named
  argument.

- items:

  `NULL` (default) or a [`list()`](https://rdrr.io/r/base/list.html) of
  filter/switch descriptors. Cannot be combined with `...` items.

- mode:

  Character. `"instant"` (default - values apply as the user changes
  them) or `"batch"` (changes are staged; an Apply button appears when
  there are pending changes). Use `"batch"` for expensive computations
  or remote data sources.

- global_controls:

  Logical. Whether to include app-level global filters (defined via
  `phs_app(global_controls = list(...))`) in this panel. Global filters
  are always rendered first, before page-level filters. Set to `FALSE`
  for pages where app-wide filters are not relevant. Default: `TRUE`.

- title:

  Character or `NULL`. Human-readable panel title used as the ARIA
  label. Default: `NULL` (auto-derived).

- id:

  Character or `NULL`. Optional HTML element ID for the panel wrapper.
  Default: `NULL` (auto-generated at materialisation time).

## Value

An object of class `c("phs_control_panel", "phs_descriptor")`.

## Filter scope and hierarchy

Filters cascade from broad to narrow: global \\\to\\ page. A component
with `filters = "all"` receives both global and page filters as AND
conditions. A component with `filters = NULL` receives no filtering.

## Filter binding

    phs_table(data)                          # Apply global + all page filters
    phs_table(data, filters = c("board"))    # Apply global + only "board" filter
    phs_table(data, filters = NULL)          # Disable all filtering

## See also

[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md),
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md),
[`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md),
[`phs_filter_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md),
[`phs_switch()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_switch.md),
[`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md)

Other filters:
[`phs_filter_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_scoped()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md),
[`phs_scoped_lookup()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_scoped_lookup.md),
[`phs_switch()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_switch.md),
[`phs_tree_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_tree_group.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Page-level panel with global filters injected automatically (default)
phs_control_panel(
  phs_filter_select("board", "Board", "NHS Board",
    choices = c("NHS Lothian", "NHS GGC", "NHS Tayside")
  ),
  phs_filter_range("year", "Year", "Year Range", min = 2020, max = 2024)
)

# Mixed filters + switch
phs_control_panel(
  phs_filter_select("board", "Board", "NHS Board", choices = boards),
  phs_switch("metric", "View by",
    choices = c("Counts" = "counts", "Rates" = "rates")
  )
)

# Panel that shows only app-level global filters (no page filters)
phs_control_panel()

# Opt out of global filter injection for this page's panel
phs_control_panel(
  phs_filter_range("year", "Year", "Year Range", min = 2020, max = 2024),
  global_controls = FALSE
)

# Batch mode for expensive queries
phs_control_panel(
  phs_filter_select("board", "Board", "NHS Board", choices = boards),
  phs_filter_range_date("period", "Date", "Date Range",
    start = "2020-01-01", end = "2024-12-31"
  ),
  mode = "batch"
)
} # }
```
