# Component design guide

## Overview

This guide documents the visual design of every phsshiny component: how
it renders, how it responds to theme changes, and how it adapts on
mobile. For API usage, see
[`vignette("content-descriptors")`](https://code.publichealthscotland.scot/phsshiny/articles/content-descriptors.md).

## KPI cards

KPI cards display headline metrics using a flat, typography-driven
design. The value dominates visually, with a subtle label above and
optional trend badge.

``` r
phs_kpi(
  title = "New cases",
  value = 35000,
  subtitle = "per 100,000",
  trend = "+2.1%",
  trend_val = "negative",
  icon = "activity"
)
```

### Visual structure

    ┌──────────────────────────┐
    │ ⬡ ACTIVITY               │  ← icon + label (uppercase, muted)
    │ 35,000                   │  ← value (large, bold)
    │ per 100,000              │  ← subtitle (muted)
    │ ↑ +2.1%                  │  ← trend badge (coloured)
    └──────────────────────────┘

### Theme modes

- **Light**: Dark text on white background, coloured trend badges
- **Dark**: Light text on dark surface, lighter trend badge colours

### Design tokens used

| Element         | CSS property                                                              |
|-----------------|---------------------------------------------------------------------------|
| Label           | `--phs-kpi-label-color`, `--phs-kpi-label-size`, `--phs-kpi-label-weight` |
| Value           | `--phs-kpi-value-size`, `--phs-kpi-value-weight`, `--phs-kpi-value-color` |
| Trend (up)      | `--phs-color-trend-positive-bg`, `--phs-color-trend-positive-fg`          |
| Trend (down)    | `--phs-color-trend-negative-bg`, `--phs-color-trend-negative-fg`          |
| Trend (neutral) | `--phs-color-trend-neutral-bg`, `--phs-color-trend-neutral-fg`            |

### Layout

KPI cards are typically placed in a
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md)
with `layout = "columns"` for side-by-side display:

``` r
phs_section("Key Metrics", layout = "columns",
  phs_kpi(title = "Cases", value = 35000, trend = "+2.1%",
          trend_val = "negative"),
  phs_kpi(title = "Deaths", value = 1500, trend = "-0.5%",
          trend_val = "negative"),
  phs_kpi(title = "Rate", value = 45.2, subtitle = "per 100k")
)
```

On mobile (\< 576px), columns stack vertically automatically.

### Accessibility

- Each KPI card has `role="group"` and `aria-label="KPI: {title}"`
- Trend direction is conveyed via icon and text (not colour alone)

## Data tables

Tables render as DT DataTables (see
[`DT::datatable()`](https://rdrr.io/pkg/DT/man/datatable.html)) inside
bslib cards with structured headers, footers, pagination, and optional
download buttons.

``` r
phs_table(
  my_data,
  caption = "Table 1: Activity by NHS Board",
  download = TRUE,
  page_length = 10,
  searchable = TRUE,
  metadata = list(source = "SMR01", coverage = "Scotland")
)
```

### Visual structure

    ┌──────────────────────────────────────┐
    │ Table 1: Activity by NHS Board       │  ← card header (title)
    │ Subtitle text if provided            │  ← subtitle (muted)
    ├──────────────────────────────────────┤
    │ Filter: [________]      [ Download ] │  ← search (if searchable) + download
    ├──────────────────────────────────────┤
    │ Area        ↕ │ Count  ↕ │ Rate  ↕   │  ← header row (sortable)
    │──────────────────────────────────────│
    │ NHS ...       │ 1200     │ 45.2      │  ← content
    │ NHS ...       │ 1800     │ 52.1      │
    │ NHS ...       │ 950      │ 38.7      │
    ├──────────────────────────────────────┤
    │ Showing 1-3 of 3    [< 1 >]          │  ← pagination
    ├──────────────────────────────────────┤
    │ Source: SMR01              [ About ] │  ← footer (metadata + link)
    └──────────────────────────────────────┘

### Card footer

The card footer uses a flex layout with metadata on the left and a link
on the right. On mobile, these stack vertically.

### Design tokens used

| Element           | CSS property                                                  |
|-------------------|---------------------------------------------------------------|
| Header border     | `--phs-color-border` (2px bottom)                             |
| Row borders       | `--phs-color-section-separator` (1px)                         |
| Header text       | `--phs-color-text-heading`                                    |
| Download button   | `--phs-color-border` (outline), `--phs-color-primary` (hover) |
| Sort indicator    | `--phs-color-primary`                                         |
| Hover row         | `--phs-color-surface-variant`                                 |
| Pagination active | `--phs-color-primary` (bg), white (fg)                        |
| Metadata text     | `--phs-color-text-muted`                                      |

### Accessibility

- Column headers use `scope = "col"` (via DT)
- Sort state conveyed via `aria-sort` attributes
- Pagination buttons are keyboard-navigable
- Search input is labelled

## Charts

Charts render inside bslib cards with optional data tabs and download
buttons. The two current rendering modes are static plots (ggplot2/base
R) and interactive plotly.

``` r
phs_chart(
  rates,
  function(data) {
    ggplot2::ggplot(data, ggplot2::aes(year, rate)) +
      ggplot2::geom_line()
  },
  title = "Figure 1: Annual trend",
  subtitle = "Scotland, 2020-2024",
  alt_text = "Line chart showing increasing trend from 2020 to 2024",
  engine = "plot",
  height = "400px"
)
```

### Chart with data tab

When `show_data_tab = TRUE`, the chart renders inside a tabbed card with
“Chart” and “Data” tabs, both reading the same filtered data:

``` r
phs_chart(
  my_data,
  function(data) {
    ggplot2::ggplot(data, ggplot2::aes(year, rate)) +
      ggplot2::geom_line()
  },
  title = "Figure 1: Annual trend",
  alt_text = "Line chart showing annual trend",
  show_data_tab = TRUE,
  download = TRUE
)
```

    ┌──────────────────────────────────────┐
    │ [Chart] [Data]          [ Download ] │  ← tab navigation + download button
    ├──────────────────────────────────────┤
    │ Figure 1: Annual trend               │  ← title (inside card header)
    │ Scotland, 2020-2024                  │  ← subtitle
    ├──────────────────────────────────────┤
    │                                      │  ← content
    │            (chart area)              │
    │                                      │
    ├──────────────────────────────────────┤
    │ Source: SMR01                        │  ← footer
    └──────────────────────────────────────┘

The download button intelligently switches between chart download (PNG)
and data download (CSV) based on the active tab.

### Design tokens used

| Element        | CSS property                                                            |
|----------------|-------------------------------------------------------------------------|
| Card header    | `--phs-color-text-heading` (title), `--phs-color-text-muted` (subtitle) |
| Tab navigation | `--phs-color-primary` (active tab)                                      |

### Accessibility

- `alt_text` is rendered as a visually hidden `<span>` for screen
  readers
- Charts have `role = "img"` and `aria-label`
- The use of the data tab is required in most cases to meet
  accessibility, however more is planned to meet these requirements.

## Text blocks

Markdown text rendered in a styled container:

``` r
phs_text("Some **bold** text and a [link](https://www.phs.scot).")
```

To link to another page in the app, give
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md)
any supporting text with a
[`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md)
among them. Pieces are joined exactly as written, so include the spaces
around the link:

``` r
phs_text(
  "Definitions are on the ",
  phs_internal_link("about the data", target_id = "about-data"),
  " page."
)
```

Links to external websites are ordinary Markdown links, as in the first
example. To load a longer block from a Markdown file, use
`phs_text_file("methodology.md")` instead.

### Visual structure

    ┌──────────────────────────────────────┐
    │ Some bold text and a link.           │  ← rendered markdown
    │                                      │
    │ • List item one                      │
    │ • List item two                      │
    └──────────────────────────────────────┘

Text blocks are wrapped in `<div class="phs-text-block">` with semantic
HTML from the markdown renderer. Links within text blocks use
`--phs-color-link` and are underlined for accessibility.

### Table support

Markdown tables are styled with PHS design tokens:

``` r
phs_text("
| Area | Count |
|------|-------|
| NHS Lothian | 1200 |
| NHS GGC | 1800 |
")
```

## Custom content

The escape hatch for arbitrary Shiny UI/server code:

``` r
phs_custom(
  ui = shiny::tagList(
    shiny::selectInput("x", "Choose", choices = c("A", "B")),
    shiny::plotOutput("my_plot")
  ),
  server = function(input, output, session) {
    output$my_plot <- shiny::renderPlot({
      plot(1:10, main = input$x)
    })
  }
)
```

Custom content is wrapped in `<div class="phs-custom-content">` and
inherits all PHS design tokens via CSS custom properties. The server
function receives `input`, `output`, and `session` from the parent app.

## Control panel

The control panel is an inline block above page content holding filters
and switches. It lays out horizontally on wide viewports and collapses
to a toggle on narrow ones. Attach it to a page via
`controls = phs_control_panel(...)`.

``` r
phs_page("Dashboard",
  controls = phs_control_panel(
    phs_filter_select("board", column = "Board",
      label = "NHS board"),
    phs_filter_range("year", column = "Year",
      label = "Year", min = 2021, max = 2025)
  ),
  phs_section("Data", phs_table(my_data))
)
```

Key design elements:

- **Inline layout** - controls sit above page content in a flex row
- **Mobile toggle** - below 768px, the panel collapses behind a toggle
  button
- **Per-filter clear** - each active filter shows a clear button next to
  its label
- **Reset all** - single button resets every filter to its default
- **Apply button** (batch mode only) - appears when staged changes exist
- **Live announcements** - aria-live region announces the active filter
  set

CSS classes: `.phs-control-panel`, `.phs-control-body`,
`.phs-control-inputs`, `.phs-filter-clear-btn`, `.phs-apply-btn`

### Select-filter variants

The select-filter family is split into three explicit constructors. Pick
the one whose shape matches your data;
[`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md)
errors on hierarchical choices and points to
[`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md).

| Constructor                                                                                                           | Shape                                                                                                                                | Notable params                                                  |
|-----------------------------------------------------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------|-----------------------------------------------------------------|
| [`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md)               | Flat vector, named vector, or named list of vectors (visual grouping)                                                                | `multiple`, `all_option`, `search`, `max_select`, `placeholder` |
| [`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md)     | Nested list; [`phs_tree_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_tree_group.md) for labelled headings | \+ `expand_level`, `multi_level`                                |
| [`phs_filter_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_search.md) | Flat or grouped, optimised for high cardinality                                                                                      | `show_group_labels`, `min_chars`, `max_results`                 |

Common-parameter reference (applies across all three):

| Parameter               | Default                 | Purpose                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
|-------------------------|-------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `id`, `column`, `label` | required                | Slot id, data column, user-visible label                                                                                                                                                                                                                                                                                                                                                                                                                 |
| `multiple`              | `FALSE`                 | Allow multiple selection. Many tree-only parameters require this.                                                                                                                                                                                                                                                                                                                                                                                        |
| `all_option`            | `"All"` (select / tree) | Label for the wrapper branch in multi-select mode. Toggling it checks every leaf. Silently dropped on single-select.                                                                                                                                                                                                                                                                                                                                     |
| `search`                | `TRUE`                  | Show the in-panel search box. Auto-suppressed for \<=5 leaves on `select` / `tree`; always on for `search`.                                                                                                                                                                                                                                                                                                                                              |
| `max_select`            | `NULL`                  | Cap on the number of selected items. Multi-select only.                                                                                                                                                                                                                                                                                                                                                                                                  |
| `placeholder`           | `NULL`                  | Trigger placeholder text when no value is selected. Falls back to “Select…” on [`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md) and [`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md), and to “Search…” on [`phs_filter_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_search.md). |
| `optional`              | `FALSE`                 | Hide the filter until added via the panel’s “Edit filters” affordance.                                                                                                                                                                                                                                                                                                                                                                                   |

Tree-only parameters
([`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md)):

| Parameter            | Default | Purpose                                                                                                       |
|----------------------|---------|---------------------------------------------------------------------------------------------------------------|
| `expand_level`       | `1L`    | How many tree levels are expanded on load.                                                                    |
| `max_select_counter` | `TRUE`  | Show the `"X / N selected"` progress counter when `max_select` is set.                                        |
| `multi_level`        | `FALSE` | Constrain live selection to one tree depth. Combined with `max_select`, enforces “N items at the same level”. |

Search-only parameters
([`phs_filter_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_search.md)):

| Parameter           | Default | Purpose                                                                            |
|---------------------|---------|------------------------------------------------------------------------------------|
| `show_group_labels` | `TRUE`  | Suffix each result with its group label when `choices` is a named list of vectors. |
| `min_chars`         | `1L`    | Minimum characters before search engages.                                          |
| `max_results`       | `50L`   | Maximum visible search results.                                                    |

See
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md)
for the complete filter system guide.

## Sections and layouts

### Rows layout (default)

Children stack vertically with section heading and optional description:

``` r
phs_section("Analysis",
  phs_text("Introduction paragraph."),
  phs_chart(admissions, function(data) plot(data), alt_text = "Trend in admissions"),
  phs_text("Conclusion paragraph.")
)
```

    ┌──────────────────────────────────────┐
    │ Analysis                             │  ← section heading (h3)
    │──────────────────────────────────────│  ← separator
    │ Introduction paragraph.              │  ← text content 1
    │                                      │
    │ (chart).                             │  ← chart content
    │                                      │
    │ Conclusion paragraph.                │  ← text content 2
    └──────────────────────────────────────┘

### Columns layout

Equal-width columns using
[`bslib::layout_columns()`](https://rstudio.github.io/bslib/reference/layout_columns.html):

``` r
phs_section("KPIs", layout = "columns", columns = 3,
  phs_kpi(title = "A", value = 100),
  phs_kpi(title = "B", value = 200),
  phs_kpi(title = "C", value = 300)
)
```

    ┌──────────────────────────────────┐
    │ KPIs                             │
    │──────────────────────────────────│
    │ ┌────────┐ ┌────────┐ ┌────────┐ │
    │ │ A      │ │ B      │ │ C      │ │
    │ │ 100    │ │ 200    │ │ 300    │ │
    │ └────────┘ └────────┘ └────────┘ │
    └──────────────────────────────────┘

### Grid layout

Responsive wrapping grid using
[`bslib::layout_column_wrap()`](https://rstudio.github.io/bslib/reference/layout_column_wrap.html):

``` r
phs_section("Metrics", layout = "grid", columns = 2,
  phs_kpi(title = "A", value = 100),
  phs_kpi(title = "B", value = 200),
  phs_kpi(title = "C", value = 300),
  phs_kpi(title = "D", value = 400)
)
```

    ┌───────────────────────────────────┐
    │ Metrics                           │
    │───────────────────────────────────│
    │ ┌──────────────┐ ┌──────────────┐ │
    │ │ A: 100       │ │ B: 200       │ │
    │ └──────────────┘ └──────────────┘ │
    │ ┌──────────────┐ ┌──────────────┐ │
    │ │ C: 300       │ │ D: 400       │ │
    │ └──────────────┘ └──────────────┘ │
    └───────────────────────────────────┘

### Section design tokens

| Element     | CSS property                                      |
|-------------|---------------------------------------------------|
| Heading     | `--phs-color-text-heading`, font-weight 600, `h3` |
| Description | `--phs-color-text-muted`                          |
| Separator   | `--phs-color-section-separator` (1px border)      |

## Dashboards and the grid

[`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md)
is a sibling of
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
aimed at information-dense requirements. Sections are arranged on a
12-column CSS grid, with each section’s `width` controlling how many
columns it occupies. Sections without an explicit width default to full
width (12 columns).

``` r
phs_dashboard("Overview", icon = "heart-pulse",
  phs_section("Headline KPIs", layout = "columns", columns = 4,
    phs_kpi(title = "A", value = 1234), phs_kpi(title = "B", value = 5678),
    phs_kpi(title = "C", value = 90.1), phs_kpi(title = "D", value = "82%")
  ),
  phs_section("Trend over time", width = "two-thirds",
    phs_chart(...)
  ),
  phs_section("By age band", width = "third",
    phs_chart(...)
  )
)
```

Named-fraction widths map to grid spans as follows:

| Name               | Span |         Visual          |
|--------------------|-----:|:-----------------------:|
| `"full"`           |   12 | `█████████████████████` |
| `"three-quarters"` |    9 | `████████████████░░░░░` |
| `"two-thirds"`     |    8 | `██████████████░░░░░░░` |
| `"half"`           |    6 | `██████████░░░░░░░░░░░` |
| `"third"`          |    4 | `███████░░░░░░░░░░░░░░` |
| `"quarter"`        |    3 | `█████░░░░░░░░░░░░░░░░` |

Integers 1–12 work too. Below the `md` viewport breakpoint every section
collapses to full width to keep dashboards usable on narrow screens.

## Page-level table of contents

Pass `toc = TRUE` to
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
to render a right-column sidebar listing every top-level
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md)
as an anchor link. The TOC collapses into an ARIA disclosure pattern
below the `lg` breakpoint (below 992px) so it doesn’t crowd the main
content.

``` r
phs_page("Annual analysis", toc = TRUE,
  phs_section("Headline trends",   phs_text("...")),
  phs_section("By health board",   phs_text("...")),
  phs_section("By deprivation",    phs_text("...")),
  phs_section("Methodology notes", phs_text("..."))
)
```

The TOC is opt-in because it consumes screen width and only adds value
on long, deeply-sectioned pages. An `IntersectionObserver` in
`phs-toc.js` highlights the active section as the user scrolls.

## Publication subtype badges

The three publication-subtype wrappers each render distinct chrome on
the home-page header:

| Wrapper                                                                                                                         | Badge / banner                                       |
|---------------------------------------------------------------------------------------------------------------------------------|------------------------------------------------------|
| [`phs_accredited_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accredited_official_stats.md) | OSR mark (right-aligned SVG)                         |
| [`phs_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats.md)                       | Standardised purple “Official statistics” pill       |
| [`phs_official_stats_in_dev()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats_in_dev.md)         | Purple pill plus an auto-injected development banner |

## Page-level components

### Navbar

The top navigation bar with PHS logo, page tabs, and “More” dropdown:

    ┌──────────────────────────────────────────────────────────┐
    │  [PHS Logo]   [ Home ] [ Data ]               [ More ]   │
    │──────────────────────────────────────────────────────────│
    │                   [ Banner - message ]                   │
    └──────────────────────────────────────────────────────────┘

The “More” dropdown contains the theme mode selector and “About” submenu
(with auto-generated about/compliance pages).

### Theme mode selector

A segmented control (Light / Dark / Auto) placed in the navbar overlay
and “More” dropdown. Multiple instances are synced automatically.

### Banner

Optional banner for test/beta/prerelease environments:

``` r
phs_publication(
  title = "My Publication",
  banner = phs_banner("test")
  # ...
)

# Custom banner
phs_banner(
  type = "custom",
  text = "Preview release — data may change",
  dismissable = TRUE
)
```

Banner types: `"test"`, `"beta"`, `"prerelease"`, `"custom"`.

### Footer

Three-row footer with metadata, compliance, and PHS branding:

    ┌──────────────────────────────────────────────────────┐
    │ Row 1: Publication details, compliance links         │
    │ Row 2: Contact details, social links                 │
    │ Row 3: Licensing and copyright                       │
    └──────────────────────────────────────────────────────┘

Footer content is generated from `metadata` passed to
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
or
[`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md).

## Responsive behaviour

All components follow a mobile-first approach:

| Breakpoint | Width     | Behaviour                          |
|------------|-----------|------------------------------------|
| Mobile     | \< 576px  | Single column, stacked content     |
| Tablet     | 576-768px | Columns begin, sidebar collapsible |
| Desktop    | \> 768px  | Full layout, sidebar visible       |

Key responsive patterns:

- **KPI columns** - stack vertically on mobile
- **Card footers** - metadata and download button stack vertically
- **Navbar** - collapses to hamburger menu
- **Filter panel** - right-aligned overlay with backdrop
- **Tables** - horizontal scroll within card

## Dark mode rendering

Every component automatically adapts to dark mode via custom CSS tokens.
No component-level code is needed — the token system handles all colour
changes. This is not officially supported yet, the structure and
functionality and included for testing. Current, the ey differences are:

| Element         | Light                   | Dark                          |
|-----------------|-------------------------|-------------------------------|
| Page background | White (`#ffffff`)       | Dark blue-grey (`#1a1a2e`)    |
| Card background | White                   | Darker blue-grey (`#252542`)  |
| Text            | Dark grey (`#333333`)   | Light grey (`#e8e8e8`)        |
| Borders         | Medium grey (`#cccccc`) | Muted purple-grey (`#3d3d5c`) |
| Brand colours   | Full saturation         | 50% tints (lighter)           |
| Trend badges    | 15% alpha backgrounds   | 20% alpha backgrounds         |
| Shadows         | Minimal                 | Slightly stronger             |

## Accessibility features

Every component includes:

- **Semantic HTML**: `<section>`, `<nav>`, `<main>`, `<header>`,
  `<footer>`
- **ARIA attributes**: `role`, `aria-label`, `aria-describedby` where
  needed
- **Keyboard navigation**: skip-to-main, focusable and operable
  components
- **Focus indicators**: `--phs-color-focus-ring`
- **Colour contrast**: all text/background combinations meet WCAG AAA
  (7:1)
- **No colour-only communication**: text / icons are used alongside
  colour
