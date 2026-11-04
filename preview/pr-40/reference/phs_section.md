# Create a section descriptor

Defines a titled group of content within a page. Sections control how
their children are arranged: vertically (flow), side-by-side (columns),
or in a responsive grid.

## Usage

``` r
phs_section(
  ...,
  description = NULL,
  layout = "rows",
  columns = NULL,
  width = "full"
)
```

## Arguments

- ...:

  Content descriptors to include in this section. A leading bare
  character scalar (or an explicit `title = "..."` named argument) is
  treated as the section heading; everything else lands as a child. When
  no title is provided, no heading (and no heading margin) is rendered -
  useful for layout-only sections such as a KPI strip in a dashboard,
  where each child carries its own label and a group heading would only
  add visual noise.

- description:

  Character or `NULL`. Descriptive text displayed below the heading and
  above the content. Default: `NULL`.

- layout:

  Character. The shape children form inside the section:

  `"rows"`

  :   Single vertical stack (one column). The `columns` parameter is
      **ignored** - use `layout = "columns"` when you need multiple
      side-by-side columns. Default.

  `"columns"`

  :   Children form side-by-side columns. Items wrap row-first
      (left-to-right in row 1, then row 2). Pair with `columns` to set
      how many visual columns are wanted.

  `"grid"`

  :   Auto-responsive grid: items occupy up to `columns` where they fit,
      then re-flow into fewer as the viewport narrows. The sizing is
      driven by a 240px minimum tile width, not by SCSS breakpoints, so
      the collapse is content-driven.

- columns:

  Integer or `NULL`. Number of visual columns for `"columns"` and
  `"grid"` layouts; ignored for `"rows"`. When `NULL` (default),
  inferred from `layout`: `"rows"` resolves to 1, `"columns"` and
  `"grid"` resolve to 2. Must be between 1 and 4 when set explicitly.

- width:

  Character or integer. Section width on the parent dashboard's
  12-column grid. Accepts a named fraction (`"full"` /
  `"three-quarters"` / `"two-thirds"` / `"half"` / `"third"` /
  `"quarter"`) or any integer from 1 to 12. **Ignored when the parent is
  a `phs_page`** - page sections always render full-width because pages
  are vertical reading columns. Default: `"full"`.

## Value

An object of class `c("phs_section", "phs_content")`.

## Responsive behaviour

Multi-column layouts collapse on narrow viewports following a single
standardised heuristic - users cannot override, this helps apps look
consistent across PHS. The collapse applies to `"columns"` layouts (and
to `"rows"` but trivially, since `"rows"` is already one column at every
width):

|             |               |             |            |
|-------------|---------------|-------------|------------|
| **columns** | **\>= 992px** | **768-991** | **\< 768** |
| 4           | 4             | 2           | 1          |
| 3           | 3             | 2           | 1          |
| 2           | 2             | 2           | 1          |
| 1           | 1             | 1           | 1          |

Layout `"grid"` uses CSS `auto-fit` instead of fixed breakpoints -
columns adapt to the viewport based on a 240px minimum tile width.

## See also

[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md),
[`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md)

Other content:
[`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md),
[`phs_text_file()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text_file.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# 4-up KPI strip (layout-only section, no heading).
phs_section(
  layout = "columns", columns = 4,
  phs_kpi(...), phs_kpi(...), phs_kpi(...), phs_kpi(...)
)

# 8/4 chart split inside a phs_dashboard - `width` controls placement
# on the parent dashboard's 12-column grid.
phs_section("Trend", width = "two-thirds", phs_chart(...))
phs_section("By health board", width = "third", phs_chart(...))

# Auto-fit grid: as many columns as fit at >=240px each, collapsing
# into fewer as the viewport narrows. Useful for KPI walls
# where the exact column count is less important than tile size.
phs_section("Indicators",
  layout = "grid", columns = 4,
  phs_kpi(...), phs_kpi(...), phs_kpi(...),
  phs_kpi(...), phs_kpi(...), phs_kpi(...)
)
} # }
```
