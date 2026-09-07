# Create a KPI / value box descriptor

Defines a key performance indicator displayed as a value box. Supports
both static values and data-driven values computed from filtered data.
Supports trend indicators, icons, and semantic colour themes.

## Usage

``` r
phs_kpi(
  title,
  value = NULL,
  subtitle = NULL,
  trend = NULL,
  trend_direction = NULL,
  icon = NULL,
  theme = "primary",
  data = NULL,
  column = NULL,
  agg = NULL,
  format = "number",
  filters = "all",
  controls = NULL
)
```

## Arguments

- title:

  Character. KPI label (e.g., `"New cases"`).

- value:

  Numeric or character, or `NULL`. The main displayed value for static
  KPIs. Must be `NULL` if using data-driven KPIs (when `data` is
  provided).

- subtitle:

  Character or `NULL`. Additional context shown below the value (e.g.,
  `"per 100,000 population"`).

- trend:

  Character or `NULL`. Trend text (e.g., `"+2.1%"`,
  `"-5 from previous year"`).

- trend_direction:

  Character or `NULL`. One of `"up"`, `"down"`, or `"neutral"`. If
  `NULL`, auto-detected from the `trend` string.

- icon:

  Character or `NULL`. A bsicons icon name for the value box showcase
  area.

- theme:

  Character. Semantic colour theme: `"primary"`, `"success"`,
  `"danger"`, `"info"`, or `"warning"`. Default: `"primary"`.

- data:

  Data frame, function, or `NULL`. For data-driven KPIs, provide the
  underlying data (can be a static data frame or a function that returns
  a data frame for reactive data). If provided, `value` must be `NULL`.
  Default: `NULL`.

- column:

  Character or `NULL`. For data-driven KPIs, the column name to
  aggregate. Required when `data` is provided.

- agg:

  Character or `NULL`. Aggregation function for data-driven KPIs:
  `"sum"`, `"mean"`, `"count"`, `"max"`, or `"min"`. Required when
  `data` is provided. Default: `NULL`.

- format:

  Character. Format for displaying computed values: `"number"`
  (comma-separated), `"percent"` (multiply by 100, add %), `"currency"`
  (GBP with £ symbol), or `"none"` (as-is). Default: `"number"`.

- filters:

  Character vector, `NULL`, or missing. Controls which page filters
  apply to this KPI's data:

  - **Missing** (default): Apply all page filters automatically

  - `c("filter1", "filter2")`: Apply only specified filters

  - `NULL`: Disable all filters for this KPI

  Only applicable for data-driven KPIs.

- controls:

  Optional
  [`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
  descriptor that scopes a control panel to this KPI alone. Defaults to
  `NULL` (the KPI inherits page- and app-level controls per the
  `controls` argument).

## Value

An object of class `c("phs_kpi", "phs_content")`.

## See also

[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md)

Other content:
[`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md),
[`phs_text_file()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text_file.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Static KPI (backward compatible)
phs_kpi("New cases", 35000, trend = "+2.1%", icon = "activity")
phs_kpi("Wait time", "4.2 weeks",
  trend = "-0.3 weeks", theme = "success"
)

# Data-driven KPI with automatic filtering
phs_kpi(
  title = "Total Cases",
  data = covid_data,
  column = "Cases",
  agg = "sum",
  format = "number",
  icon = "activity"
)

# Data-driven KPI with specific filters
phs_kpi(
  title = "Average Wait Time",
  data = waiting_times,
  column = "WaitDays",
  agg = "mean",
  format = "number",
  filters = c("board"), # Only apply board filter
  subtitle = "days"
)

# Data-driven KPI with no filters
phs_kpi(
  title = "National Total",
  data = national_data,
  column = "Population",
  agg = "sum",
  format = "number",
  filters = NULL # Show unfiltered total
)
} # }
```
