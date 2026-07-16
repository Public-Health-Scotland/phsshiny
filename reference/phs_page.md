# Create a page descriptor

Defines a top-level navigation tab in a PHS application. Each page
appears as a tab in the navbar and contains one or more content
descriptors (typically `phs_section` objects).

## Usage

``` r
phs_page(
  title,
  ...,
  icon = NULL,
  id = NULL,
  subtitle = NULL,
  controls = NULL,
  toc = FALSE
)
```

## Arguments

- title:

  Character. Page title displayed in the navigation tab.

- ...:

  Content descriptors (`phs_section`, `phs_table`, `phs_kpi`, etc.) to
  include on this page. Each must inherit from `"phs_content"`.

- icon:

  Character or `NULL`. A bsicons icon name for the navigation tab (e.g.,
  `"house"`, `"bar-chart"`). Default: `NULL`.

- id:

  Character or `NULL`. A custom identifier for the page. Auto-generated
  from position if `NULL`. Must be a valid HTML ID. Default: `NULL`.

- subtitle:

  Character or `NULL`. Optional short context line rendered below the
  page H1 in the per-page header. Used sparingly to give a page extra
  framing (e.g. "Quarterly admissions view") that doesn't fit in the
  page title alone. Default: `NULL` (no subtitle).

- controls:

  Either a
  [`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md)
  descriptor, `NULL` (default), or `FALSE`. The default (`NULL`) renders
  an implicit control panel iff the app declares `global_controls`, so
  that app-level filters always have UI to manage them. Pages that
  contribute their own filters should pass an explicit
  [`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md).
  Pass `FALSE` to suppress the panel on this page even when global
  filters exist; a warning is emitted if data components would still be
  affected by those hidden filters.

- toc:

  Logical. When `TRUE`, renders a sticky table-of-contents sidebar on
  the right listing every top-level
  [`phs_section`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md)
  with a non-empty title. Each link scrolls to the corresponding section
  anchor and the active section is highlighted. On small viewports the
  sidebar collapses to a `<details>` accordion above the main content.
  Nested sections (sub-sections within a section) are NOT included in
  the TOC. Default: `FALSE`.

## Value

An object of class `c("phs_page", "phs_content")`.

## See also

[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md),
[`phs_app()`](https://public-health-scotland.github.io/phsshiny/reference/phs_app.md)

Other pages:
[`phs_dashboard()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dashboard.md),
[`phs_home_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_home_page.md),
[`phs_internal_link()`](https://public-health-scotland.github.io/phsshiny/reference/phs_internal_link.md),
[`phs_navigate()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate.md),
[`phs_navigate_back()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate_back.md),
[`phs_topic()`](https://public-health-scotland.github.io/phsshiny/reference/phs_topic.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_page("Summary",
  phs_section(
    "Key Findings",
    phs_kpi("Cases", 1234)
  ),
  icon = "house"
)

# Page with filter panel
phs_page("Dashboard",
  controls = phs_control_panel(
    phs_filter_select("board",
      column = "Board", label = "NHS Board",
      choices = c("Borders", "Fife")
    )
  ),
  phs_section(
    "Filtered Data",
    phs_table(data) # Automatically filtered
  ),
  icon = "speedometer2"
)
} # }
```
