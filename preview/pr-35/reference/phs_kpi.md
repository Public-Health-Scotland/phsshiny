# Create a KPI / value box descriptor

Defines a key performance indicator displayed as a value box. A card
normally computes its number from data, so `data` comes first, the same
as
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
and
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md).
A static `value` is the exception.

    phs_kpi(admissions, column = "n", calc = "sum", title = "Admissions")

    phs_kpi(title = "Boards reporting", value = 14)

Each card carries its own data. Cards in a row are often drawn from
different pre-aggregated tables, so no container supplies it for them.

## Usage

``` r
phs_kpi(
  data = NULL,
  column = NULL,
  calc = NULL,
  format = "number",
  title,
  subtitle = NULL,
  tag = NULL,
  trend = NULL,
  trend_label = NULL,
  trend_val = "neutral",
  icon = NULL,
  value = NULL,
  filters = "all",
  controls = NULL
)
```

## Arguments

- data:

  Data frame, function,
  [`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
  declaration, or `NULL`. The data the card computes from, either a data
  frame, a function returning one for reactive data, or a declaration.
  Cards handed the same declaration, or the same data frame, share one
  read of it. Supply this with `column` and `calc`, or supply `value`
  instead for a static card. Default: `NULL`.

- column:

  Character or `NULL`. The column to aggregate. Required when `data` is
  given.

- calc:

  Character or `NULL`. How to aggregate `column`: `"sum"`, `"mean"`,
  `"median"`, `"count"`, `"max"`, or `"min"`. Required when `data` is
  given. Default: `NULL`.

- format:

  Character. How to display the number: `"number"` (comma-separated),
  `"percent"` (multiply by 100, add %), `"currency"` (GBP with £
  symbol), or `"none"` (as-is). Default: `"number"`.

- title:

  Character. KPI label (e.g., `"New cases"`). Required.

- subtitle:

  Character or `NULL`. A plain-language summary line shown below the
  value (e.g., `"Approaching the 95% threshold"`).

- tag:

  Character or `NULL`. A short qualifier / source / period note pinned
  to the bottom of the card (e.g., `"Scotland 2024/25"`).

- trend:

  Number, character string, or `NULL`. The trend shown in the pill, with
  two modes. A **number** is a baseline, and the change from `value` is
  computed automatically (for example `value = 0.86, trend = 0.85` shows
  a rise of one point). A **string** is shown as written (for example
  `trend = "-0.2 days"`), with the arrow taken from an explicit leading
  `+` or `-`. `NULL` draws no pill.

- trend_label:

  Character or `NULL`. The comparison note appended inside the pill for
  a numeric `trend` (for example `"vs 95% target"`). Ignored for a
  string `trend`.

- trend_val:

  Character. The meaning of an *increase* in the value, used to colour
  the pill: `"positive"` (an increase is good, so up is green and down
  is rust), `"negative"` (an increase is bad, so up is rust and down is
  green), or `"neutral"` (no good or bad meaning, a graphite pill).
  Default: `"neutral"`. Because it is a rule rather than a fixed
  outcome, the pill colour is recomputed on every data refresh and
  cannot go stale.

- icon:

  Character or `NULL`. A bsicons icon name shown as a chip in the
  top-right of the card. Opt-in, no icon is shown by default.

- value:

  Numeric or character, or `NULL`. The number shown on a static card.
  Supply this instead of `data`, never both. Default: `NULL`.

- filters:

  Character vector or `NULL`. Which page filters apply to this card's
  data:

  - `"all"` (default): apply every page filter

  - `c("filter1", "filter2")`: apply only these filters

  - `NULL`: apply no filters

  Only meaningful when `data` is given.

- controls:

  Optional
  [`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
  descriptor that scopes a control panel to this KPI alone. Defaults to
  `NULL` (the KPI inherits page- and app-level controls per the
  `controls` argument).

## Value

An object of class `"phs_kpi"` (inheriting from `"phs_content"`). A
data-driven card also carries `"phs_kpi_data"` and a static card
`"phs_kpi_static"`, so the two shapes render through separate methods.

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
# The common case: the card computes its number from data.
phs_kpi(covid_data,
  column = "Cases", calc = "sum",
  title = "Total cases", icon = "activity"
)

# Apply only some of the page filters.
phs_kpi(waiting_times,
  column = "WaitDays", calc = "mean",
  title = "Average wait time", subtitle = "days",
  filters = c("board")
)

# Ignore the page filters entirely, for a national total.
phs_kpi(national_data,
  column = "Population", calc = "sum",
  title = "National total", filters = NULL
)

# A static card, with a string trend shown as written.
phs_kpi(
  title = "New cases", value = 35000, trend = "+2.1%",
  trend_val = "negative", icon = "activity"
)

# A static card with a numeric trend (a baseline). Pass the raw proportion
# as `value` rather than a "71.2%" string, so the change can be computed,
# and use `format = "percent"` to render it.
phs_kpi(
  title = "A&E 4-hour performance", value = 0.712, format = "percent",
  trend = 0.95, trend_label = "vs 95% standard", trend_val = "positive",
  subtitle = "Below the 95% standard", tag = "NHS Scotland Q1 2025"
)
} # }
```
