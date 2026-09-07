# Create a chart / visualisation descriptor

Defines a chart or visualisation. Used to provide a render function that
returns a plot object; the framework handles all Shiny wiring
(`renderPlot`, `plotOutput`, etc.) automatically.

## Usage

``` r
phs_chart(
  render_func,
  title = NULL,
  subtitle = NULL,
  alt_text = NULL,
  type = "plot",
  height = "400px",
  data = NULL,
  show_data_tab = FALSE,
  download = TRUE,
  metadata = NULL,
  filters = "all",
  controls = NULL,
  collapsible_controls = NULL
)
```

## Arguments

- render_func:

  Function. A function that returns a plot object. For static charts,
  use `function() { ... }`. The function is called inside a
  `renderPlot()` (or `renderPlotly()`) context.

- title:

  Character or `NULL`. Chart title displayed prominently above the
  chart.

- subtitle:

  Character or `NULL`. Subtitle providing additional context, displayed
  below the title in smaller, muted text.

- alt_text:

  Character or `NULL`. Alternative text for accessibility. Describes
  what the chart shows.

- type:

  Character. Rendering type: `"plot"` for static plots (base R, ggplot2)
  or `"plotly"` for interactive plotly charts. Default: `"plot"`.

- height:

  Character. CSS height of the chart area. Default: `"400px"`.

- data:

  Data frame or function, or `NULL`. The underlying data for the chart.
  Can be a static data frame or a function that returns a data frame
  (for reactive data). Used to populate the data tab when
  `show_data_tab = TRUE`. Default: `NULL`.

- show_data_tab:

  Logical. Whether to show a "Data" tab alongside the chart, displaying
  the underlying data as a table. Requires `data` to be provided.
  Default: `FALSE`.

- download:

  Logical. Whether to show a download button for exporting the chart as
  an image. Default: `TRUE`.

- metadata:

  Named list or `NULL`. Metadata to display in the footer, such as
  `source`, `data_period`, `notes`, etc. These are displayed as
  supplementary information below the chart. Default: `NULL`.

- filters:

  Character. Controls which page filters apply to this chart's data:

  - `"all"` (default): Apply all page filters automatically

  - `c("filter1", "filter2")`: Apply only specified filters

  - `NULL`: Disable all filters for this chart

  Only applicable when `data` is provided. Filter application occurs
  before the `render_func` is called, so the render function receives
  pre-filtered data.

- controls:

  Optional
  [`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
  descriptor that scopes a control panel to this chart alone. Defaults
  to `NULL` (the chart inherits page- and app-level controls per the
  `controls` argument).

- collapsible_controls:

  Logical or `NULL`. When `TRUE`, the chart's filter panel, Chart/Data
  toggle and download button(s) collapse into a "Controls" disclosure
  that is closed by default. The "Filtered by:" caption stays visible at
  all times for governance. When `FALSE`, controls always render inline.
  When `NULL` (default), the chart inherits the parent
  [`phs_dashboard`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md)`(compact_charts = ...)`
  setting - so opting in at the dashboard level flips every chart unless
  the chart sets its own value.

## Value

An object of class `c("phs_chart", "phs_content")`.

## See also

[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)

Other content:
[`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md),
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md),
[`phs_text_file()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text_file.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Static ggplot2 chart with automatic filtering
phs_chart(
  render_func = function(data) {
    ggplot2::ggplot(data, ggplot2::aes(wt, mpg)) +
      ggplot2::geom_point()
  },
  title = "Weight vs MPG",
  alt_text = "Scatter plot showing inverse relationship",
  data = mtcars # Will be filtered by page filters
)

# Interactive plotly chart
phs_chart(
  render_func = function() {
    plotly::plot_ly(mtcars, x = ~wt, y = ~mpg)
  },
  type = "plotly"
)

# Chart with data tab
phs_chart(
  render_func = function() {
    plot(mtcars$wt, mtcars$mpg)
  },
  title = "Weight vs MPG",
  data = mtcars,
  show_data_tab = TRUE
)

# Chart with filters disabled
phs_chart(
  render_func = function(data) {
    plot(data$wt, data$mpg)
  },
  data = mtcars,
  filters = NULL # Don't apply page filters
)
} # }
```
