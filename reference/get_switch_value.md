# Read a switch control value

Reads the current value of a
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md)
control from within a reactive context, such as inside `render_func` of
[`phs_chart()`](https://public-health-scotland.github.io/phsshiny/reference/phs_chart.md)
or inside a
[`phs_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_custom.md)
server function. The switch must have been declared in the same page's
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md).

## Usage

``` r
get_switch_value(
  id,
  default = NULL,
  page_id = NULL,
  session = shiny::getDefaultReactiveDomain()
)
```

## Arguments

- id:

  Character. The switch ID (as passed to
  [`phs_switch`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md)`(id = ...)`).

- default:

  Value to return when the switch is not yet registered or carries no
  value. Strongly recommended for chart / KPI render functions: switch
  reactives can fire before the panel server has finished registering
  them on the first paint, and downstream code that assumes a scalar
  (e.g. `if (metric == "Rate")`) will fail with
  `argument is of length zero` on `NULL`. Supplying a `default`
  eliminates the race.

- page_id:

  Character or `NULL`. Explicit page id to look up. When `NULL` (the
  default) the function resolves to the page id the framework set for
  the current render context, falling back to the `"global_"` prefix.
  Pass this explicitly only when reaching across pages.

- session:

  Shiny session object. Defaults to the current reactive domain, so it
  can usually be omitted inside reactive expressions.

## Value

The currently selected switch value, or `default` if the switch has not
yet been registered or the value is not available.

## See also

[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md),
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md)

Other filter-access:
[`get_active_filters()`](https://public-health-scotland.github.io/phsshiny/reference/get_active_filters.md),
[`phs_get_data()`](https://public-health-scotland.github.io/phsshiny/reference/phs_get_data.md),
[`phs_require_data()`](https://public-health-scotland.github.io/phsshiny/reference/phs_require_data.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Inside a chart render function - read a "metric" switch
phs_chart(
  render_func = function(data) {
    # `default` removes the need for a trailing %||% and makes the
    # contract explicit at the call site.
    metric <- get_switch_value("metric", default = "counts")
    col <- if (metric == "counts") "Admissions" else "Rate"
    barplot(data[[col]])
  },
  data = hospital_data
)
} # }
```
