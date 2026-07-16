# Content Descriptors

Functions for defining application content declaratively. These are used
as constructors to describe pages, sections, KPIs, tables, charts, and
text blocks. The framework then materialises them into Shiny UI and
server code automatically.

Content descriptors are inert S3 objects (plain lists with a class).
They carry no Shiny dependencies and can be created, inspected, and
tested without a running Shiny session.

## Hierarchy

- **phs_page** - A top-level navigation tab in publication-mode apps.
  Stacks sections vertically in a single reading column. Can optionally
  have a `phs_control_panel`.

- **phs_dashboard** - A sibling of `phs_page` for data-explorer apps.
  Places sections on a 12-column CSS grid where each section's `width`
  controls how many columns it spans. See
  [`phs_dashboard()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dashboard.md).

- **phs_topic** - Groups multiple pages or dashboards under a single
  navbar dropdown.

- **phs_control_panel** - An always-visible control bar containing
  filter and switch descriptors (see
  [`phs_filter_select`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md),
  [`phs_switch`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md)).

- **phs_section** - A titled group within a page or dashboard. Controls
  how its children flow (`"rows"`, `"columns"`, `"grid"`). When inside a
  `phs_dashboard`, also controls its own width on the dashboard grid via
  `width`.

- **phs_kpi** - A key performance indicator / value box.

- **phs_table** - A data table (rendered via DT).

- **phs_chart** - A chart or visualisation.

- **phs_text** - A block of Markdown text.

- **phs_custom** - An escape hatch for arbitrary Shiny UI.
