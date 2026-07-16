# Create a dashboard page descriptor

A `phs_dashboard` is a sibling of
[`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md)
intended for
[`phs_data_explorer()`](https://public-health-scotland.github.io/phsshiny/reference/phs_data_explorer.md)
apps. Where `phs_page` stacks sections vertically in a single reading
column, a dashboard places sections on a 12-column CSS grid - sections
control their own width via the `width` argument on
[`phs_section`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md).
Dashboards inherit the same compact header and rhythm as content pages,
so navigating between page-mode and dashboard-mode tabs feels
continuous.

Dashboards may also be used inside a
[`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md)
(e.g. an interactive companion to a release), while pages may also
appear inside a `phs_data_explorer` (e.g. a long-form methodology page).
The package does not enforce strict mode separation. However, more
specific layouts/subtypes may be developed over time to meet specific
needs.

## Usage

``` r
phs_dashboard(
  title,
  ...,
  id = NULL,
  icon = NULL,
  subtitle = NULL,
  controls = NULL,
  compact_charts = FALSE
)
```

## Arguments

- title:

  Character. Page title shown in the navbar tab and used as the
  dashboard's H1.

- ...:

  `phs_section` (or other `phs_content`) descriptors that make up the
  dashboard body. Sections place themselves on the dashboard grid via
  the `width` argument; see
  [`phs_section`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md).

- id:

  Character or `NULL`. Stable page id for routing (`#/<id>`).
  Auto-generated from `title` when `NULL`.

- icon:

  Character or `NULL`. bsicons icon name shown beside the navbar tab
  title.

- subtitle:

  Character or `NULL`. Short context line shown in the dashboard header
  below the title.

- controls:

  A
  [`phs_control_panel`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md)
  descriptor or `NULL`/`FALSE`. Same semantics as
  [`phs_page`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md)`(controls = ...)`:
  `NULL` renders an implicit panel if the app declared
  `global_controls`; `FALSE` opts out.

- compact_charts:

  Logical. When `TRUE`, every
  [`phs_chart`](https://public-health-scotland.github.io/phsshiny/reference/phs_chart.md)
  on this dashboard collapses its filter panel, Chart/Data toggle and
  download button(s) into a "Controls" dropdown that's closed by
  default. The "Filtered by:" caption stays visible at all times for
  governance / transparency. Individual charts can override with
  `phs_chart(collapsible_controls = ...)`. Use this to recover vertical
  space on dashboards where charts share tight tile widths and the
  at-a-glance view matters more than immediate visibility of every
  control. Default: `FALSE`.

## Value

An object of class `c("phs_dashboard", "phs_content")`.

## See also

[`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md),
[`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md),
[`phs_data_explorer()`](https://public-health-scotland.github.io/phsshiny/reference/phs_data_explorer.md)

Other pages:
[`phs_home_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_home_page.md),
[`phs_internal_link()`](https://public-health-scotland.github.io/phsshiny/reference/phs_internal_link.md),
[`phs_navigate()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate.md),
[`phs_navigate_back()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate_back.md),
[`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md),
[`phs_topic()`](https://public-health-scotland.github.io/phsshiny/reference/phs_topic.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_dashboard("Cardiovascular surveillance",
  subtitle = "Q4 2025, provisional",
  icon = "heart-pulse",
  # Headerless KPI strip across the full row.
  phs_section(
    layout = "columns", columns = 4,
    phs_kpi("Admissions", value = 12402),
    phs_kpi("Mortality / 100k", value = 146),
    phs_kpi("Bed days", value = 87211),
    phs_kpi("Average stay (days)", value = 7.0)
  ),
  # 8/4 split: trend chart + companion donut.
  phs_section("Trend", width = "two-thirds", phs_chart(...)),
  phs_section("By health board", width = "third", phs_chart(...))
)
} # }
```
