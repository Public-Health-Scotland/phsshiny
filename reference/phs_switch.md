# Switch control

Creates a segmented switch control for toggling between named options -
for example switching between "Counts" and "Rates" metrics. Unlike
filters, a switch does not remove rows from data; it signals a change in
*how* data is displayed.

Switch values are stored in `session$userData` under a key derived from
the page scope and switch ID. Use
[`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md)
to read the current value inside `render_func` or custom server code.

A `phs_switch` is placed inside
[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md),
alongside any filter descriptors.

## Usage

``` r
phs_switch(id = NULL, label, choices, selected = NULL, optional = FALSE)
```

## Arguments

- id:

  Character. Switch input ID (unique within page).

- label:

  Character. Label displayed above the switch buttons.

- choices:

  Named or unnamed character vector of option values. When named, names
  are shown to users and values are stored/returned by
  [`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md).

- selected:

  Character or `NULL`. Default selected value. When `NULL` the first
  choice is selected.

- optional:

  Logical. Whether the switch is hidden until the user adds it via the
  "+ Add filter" menu. Default: `FALSE`.

## Value

A `phs_switch` descriptor object.

## See also

[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md),
[`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md)

Other filters:
[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_scoped()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_search.md),
[`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md),
[`phs_scoped_lookup()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_scoped_lookup.md),
[`phs_tree_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_tree_group.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Toggle between display metrics in a control panel
phs_control_panel(
  phs_filter_select("board", "Board", "NHS Board", choices = boards),
  phs_switch(
    id       = "metric",
    label    = "View by",
    choices  = c("Counts" = "counts", "Rates" = "rates"),
    selected = "counts"
  )
)

# Read the switch value inside a chart render function
phs_chart(
  render_func = function(data) {
    metric <- phs_get_switch_value("metric") %||% "counts"
    col <- if (metric == "counts") "Admissions" else "Rate"
    barplot(data[[col]], names.arg = data[["Year"]])
  },
  data = hospital_data
)
} # }
```
