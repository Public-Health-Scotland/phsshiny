# Create a chart / visualisation descriptor

Defines a chart. Pass the data, then a function that draws it. The
framework handles the Shiny wiring (`renderPlot`, `plotOutput`, and the
plotly equivalents) automatically.

    phs_chart(
      admissions,
      function(data) ggplot2::ggplot(data, ggplot2::aes(year, n)) +
        ggplot2::geom_line(),
      title    = "Admissions over time",
      alt_text = "Admissions rising steadily from 2019 to 2024"
    )

The drawing function receives the filtered data as its first argument,
so the parameter can be called anything. Declaring the data on the
descriptor rather than wrangling it inside the drawing function is what
lets filters, the data tab and the CSV download all see the same data. A
visual with no data of its own belongs in
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md).

## Usage

``` r
phs_chart(
  data,
  render_func,
  title = NULL,
  subtitle = NULL,
  alt_text,
  engine = "plot",
  height = "400px",
  show_data_tab = TRUE,
  download = TRUE,
  download_all_rows = FALSE,
  metadata = NULL,
  filters = "all",
  controls = NULL,
  collapsible_controls = NULL
)
```

## Arguments

- data:

  Data frame, function, or
  [`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
  declaration. The data the chart draws, either a data frame, a function
  returning one for reactive data, or a declaration. Components handed
  the same declaration, or the same data frame, share one read of it.
  Required, and passed to `render_func` after the page filters have been
  applied.

- render_func:

  Function. Draws the chart and returns the plot object. Called with the
  filtered data as its only argument, so `function(data)`, `function(d)`
  and `\(df)` are all equivalent. Runs inside a `renderPlot()` or
  `renderPlotly()` context.

- title:

  Character or `NULL`. Chart title displayed prominently above the
  chart.

- subtitle:

  Character or `NULL`. Subtitle providing additional context, displayed
  below the title in smaller, muted text.

- alt_text:

  Character. A description of what the chart shows, for screen reader
  users. Required, because a chart without one fails WCAG 2.2 AA. Pass
  `NA` for a purely decorative chart that adds nothing beyond the
  surrounding text.

- engine:

  Character. Which renderer draws the chart: `"plot"` for static plots
  (base R, ggplot2) or `"plotly"` for interactive plotly charts.
  Default: `"plot"`.

- height:

  Character. CSS height of the chart area. Default: `"400px"`.

- show_data_tab:

  Logical. Whether to show a "Data" tab alongside the chart, displaying
  the underlying data as a table. On by default, because a chart alone
  is not accessible to every reader and the table gives the same
  information in a form screen readers can navigate. Default: `TRUE`.

- download:

  Logical. Show a "Download" button that opens the download dialog,
  where a reader chooses format, size, rows and file name. A chart
  offers its image and its data. Default: `TRUE`.

- download_all_rows:

  Logical. Offer "All rows" in the download dialog as well as the rows
  currently shown. Leave `FALSE` for data that must only leave the app
  in its filtered form. Default: `FALSE`.

- metadata:

  Named list or `NULL`. Metadata to display in the footer, such as
  `source`, `data_period`, `notes`, etc. These are displayed as
  supplementary information below the chart. Default: `NULL`.

- filters:

  Character. Controls which page filters apply to this chart's data:

  - `"all"` (default): Apply all page filters automatically

  - `c("filter1", "filter2")`: Apply only specified filters

  - `NULL`: Disable all filters for this chart

  Filters are applied before `render_func` is called, so the drawing
  function always receives filtered data.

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
# ggplot2 chart, filtered by the page filters automatically
phs_chart(
  mtcars,
  function(data) {
    ggplot2::ggplot(data, ggplot2::aes(wt, mpg)) +
      ggplot2::geom_point()
  },
  title = "Weight vs MPG",
  alt_text = "Scatter plot showing heavier cars reach fewer miles per gallon"
)

# The parameter name is up to you, only the position matters
phs_chart(mtcars, \(d) plot(d$wt, d$mpg),
  alt_text = "Scatter plot of weight against miles per gallon"
)

# Interactive plotly chart
phs_chart(
  mtcars,
  function(data) plotly::plot_ly(data, x = ~wt, y = ~mpg),
  engine = "plotly",
  alt_text = "Interactive scatter plot of weight against miles per gallon"
)

# With a data tab, and ignoring the page filters
phs_chart(
  mtcars,
  function(data) plot(data$wt, data$mpg),
  title         = "Weight vs MPG",
  alt_text      = "Scatter plot of weight against miles per gallon",
  show_data_tab = TRUE,
  filters       = NULL
)

# A decorative chart that the surrounding text already explains
phs_chart(mtcars, function(data) plot(data$wt), alt_text = NA)
} # }
```
