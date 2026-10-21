# Filters and interactivity

## Overview

The phsshiny control panel lets you add interactive filtering to any
page without writing Shiny server code. Filters are declared as **filter
descriptors** inside a
[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md),
and the framework automatically binds them to data-displaying components
([`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)).

Key features:

- **Filter sidebar** — page and global filters render in a sidebar on
  the right of the page content, one labelled group per scope. A
  “Filters” control in the navbar shows and hides it, and appears only
  on a page that has filters. On wide screens the control collapses the
  sidebar entirely, giving its width back to the page content. Below
  992px it opens the sidebar as a drawer instead.
- **Component toolbar** — a filter panel attached directly to one
  [`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
  /
  [`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
  /
  [`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
  stays in that component’s card, as a labelled toolbar rather than a
  sidebar group.
- **Automatic binding** — tables, charts and KPIs filter without server
  code.
- **Per-component opt-out** — disable or select specific filters per
  component.
- **App-level globals** — filters declared once on
  `phs_app(global_controls = …)` appear on every page and share state as
  the user navigates.
- **Instant or batch mode** — instant changes apply immediately, batch
  will stage until the user clicks “Apply filters”.
- **Accessible** — keyboard navigation, live announcements, focus
  management.

## Quick start

``` r
library(phsshiny)

hospital_data <- data.frame(
  Board      = rep(c("NHS Orkney", "NHS Shetland", "NHS Western Isles"), each = 4),
  Year       = rep(2021:2024, 3),
  Admissions = c(1200, 1300, 1250, 1400,
                 2100, 2200, 2150, 2300,
                  900,  950,  920,  980)
)

app <- phs_app(
  type  = "data_explorer",
  title = "Activity",
  pages = list(
    phs_page("Dashboard",
      controls = phs_control_panel(
        phs_filter_select("board",
          column   = "Board",
          label    = "NHS board",
          multiple = TRUE,
          all_option = "All boards"
        ),
        phs_filter_range("year",
          column = "Year",
          label  = "Year",
          min    = 2021, max = 2024
        )
      ),
      phs_section("Key Metrics",
        layout = "columns",
        phs_kpi(title = "Total admissions",
          data = hospital_data, column = "Admissions", calc = "sum"),
        phs_kpi(title = "National total",
          data = hospital_data, column = "Admissions", calc = "sum",
          filters = NULL) # opts out of all page filters
      ),
      phs_section("Data",
        phs_table(hospital_data, caption = "Hospital Activity")
      )
    )
  )
)
```

## How it works

The framework wires filter inputs to a reactive page-scoped store, then
hands each data component a pre-filtered copy of the stored data.

``` mermaid
flowchart LR
  F["Filter inputs<br/>phs_filter_*"] --> S[("session$userData<br/>page-scoped slots")]
  S --> R["make_filtered_bundle()"]
  R --> D{"filtered data<br/>+ outcomes"}
  D --> T["phs_table()"]
  D --> C["phs_chart()"]
  D --> K["phs_kpi()"]
  D --> CAP["\"Filtered by\" caption"]
  G["phs_get_active_filters() /<br/>phs_get_data()"] -. reads .-> S
```

When you do need the filter state in custom code, read it with
[`phs_get_active_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_active_filters.md),
[`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md),
or
[`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md).
Then, see
[`vignette("metadata-and-compliance")`](https://code.publichealthscotland.scot/phsshiny/articles/metadata-and-compliance.md)
for how components surface their data source.

### 1. Declare filters in a control panel

Filters live inside a
[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
attached to a
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
(or component) via `controls = …`. Each descriptor needs an `id`, the
data `column` it filters on, a `label`, and type-specific parameters.

``` r
phs_control_panel(
  phs_filter_select("board",
    column = "Board", label = "NHS board"),
  phs_filter_range("year",
    column = "Year", label = "Year",
    min = 2021, max = 2024)
)
```

### 2. Components auto-filter

When a page has a control panel, every component that contains data on
that page automatically receives the filtered data.

``` r
# All of these filter automatically:
phs_table(hospital_data)
phs_chart(hospital_data, function(data) { ... }, alt_text = "Admissions by board")
phs_kpi(title = "Total", data = hospital_data, column = "Admissions", calc = "sum")
```

### 3. Instant vs batch mode

By default the panel is in **instant** mode, every input change runs the
filtering and updates the data. For heavy datasets or complex filtering
you can switch to **batch** mode. The batch shows an “Apply filters”
button whenever changes exist, the components only update when the user
clicks it.

``` r
phs_control_panel(
  phs_filter_select(...),
  phs_filter_range(...),
  mode = "batch"
)
```

## The filter sidebar

A page carrying any filters — its own, or app-level globals it inherits
— renders a sidebar on the right of the page content. Every other page
component (a contents list from `phs_page(toc = TRUE)`, the main
content) sits to its left, so the sidebar never displaces what the
reader is looking at.

The sidebar groups filters by scope, one labelled `<fieldset>` per
group:

- **“All pages”** for app-level `global_controls`.
- **“This page”** for the page’s own
  [`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md).

An app with a single content page merges the “All pages” group into
“This page”, because naming an “all pages” scope would mislead when
there is only one page to apply to.

Each group has its own Reset button, sitting across from the group name
and shown once that group holds a value away from its default. A footer
at the foot of the sidebar carries “Reset all”, and in batch mode an
“Unsaved changes” line plus the “Apply” button. The footer stays hidden
until it has one of these to show.

The sidebar has no internal scrolling. It grows to fit its filters and
stays in view, sticky below the navbar, while it fits the window. A page
with more filters than the window can show scrolls the whole page
instead.

A “Filters” control sits at the right-hand end of the navbar, at every
width, and shows only on a page that has filters. It reads “Show
filters” or “Hide filters” for what it will do next. On wide screens it
collapses the sidebar entirely, and the page grid gives the sidebar’s
column back to the content, so a collapsed sidebar leaves no rail. The
collapsed choice lasts for the browser session. Below 992px the same
control opens the sidebar as a drawer instead. The drawer opens over the
content with a backdrop, keeps focus inside it, and returns focus to the
navbar control when it closes (Escape, the backdrop, or the sidebar’s
own “Close” button all close it). The sidebar’s own header also carries
a “Hide filters” button doing the same job as the navbar control, so a
reader already inside it does not need to move focus back to the navbar
first.

Dropdowns inside the sidebar open leftwards, over the page content,
capped at roughly 28rem so a long option list never forces the page to
scroll sideways. The scoped filter’s level dropdown is the exception,
because its trigger sits mid-row rather than at the sidebar’s edge, so
it keeps opening rightwards.

A component-scoped filter panel — one attached directly to a single
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
/
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
/
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
via `controls = phs_control_panel(...)` — is not part of this sidebar.
It stays inside that component’s card, rendered as a toolbar labelled
“Chart options”, “Table options”, or “Card options” for a
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
rather than a sidebar group.

## Filter types

The select family is split into two explicit constructors. Pick the one
that matches the shape of your data.

| Constructor                                                                                                       | Pattern                                                       | Use when                                                            |
|-------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------|---------------------------------------------------------------------|
| [`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md)           | Flat dropdown (optional visual grouping, optional search box) | Single attribute, any option count                                  |
| [`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md) | Hierarchical tree-select                                      | Genuine tree-shaped data, want expand/collapse, `multi_level`, etc. |

Plus the range and custom variants:

| Constructor                                                                                                     | Pattern                     | Use when                              |
|-----------------------------------------------------------------------------------------------------------------|-----------------------------|---------------------------------------|
| [`phs_filter_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md)           | Numeric min/max             | Continuous numeric range              |
| [`phs_filter_range_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range_date.md) | Date min/max                | Date range                            |
| [`phs_filter_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_custom.md)         | Custom UI + filter function | Escape hatch for anything not covered |

### `phs_filter_select()` — flat dropdown

Single or multi-select dropdown over a flat choice list. Optionally
takes a named list of vectors for **visual grouping** — group names
render as non-selectable headings, but the underlying selection
semantics stay flat.

``` r
# Single-select listbox: pick exactly one metric.
phs_filter_select(
  id      = "metric",
  column  = "Metric",
  label   = "Metric",
  choices  = c("Admissions", "Bed days", "Length of stay"),
  selected = "Admissions"
)

# Multi-select with "All" branch (default for multiple = TRUE).
phs_filter_select(
  id         = "care",
  column     = "Care",
  label      = "Care type",
  choices    = c("Primary", "Secondary", "Tertiary"),
  multiple   = TRUE,
  all_option = "All care types"
)

# Visually grouped as a named list of vectors. Group names render as
# non-selectable headings - the filter operates on the leaf values.
phs_filter_select(
  id = "referral", column = "Referral", label = "Referral",
  choices = list(
    Primary  = c("Community nursing", "General Practice (GP)", "Pharmacy"),
    Secondary  = c("Emergency department", "Minor injuries")
  ),
  multiple = TRUE
)
```

For high option counts, add a search box with `search = TRUE` (the
default) and a `placeholder` such as `"Search..."`. It appears once the
list has more than five options, the same rule every select variant
follows.

``` r
phs_filter_select(
  id = "area_search", column = "Area", label = "Find an area",
  choices = list(
    "Health board" = c(...),
    "HSCP"         = c(...),
    "GP practice"  = c(...)
  ),
  placeholder = "Search NHS boards, HSCPs, or practices..."
)
```

The `selected` argument doubles as the filter’s documented default. The
per-filter “Clear” button hides whenever the input value matches
`selected` (i.e. there is nothing to clear back to). This is independent
from “is any filter applied?” — a filter declared with
`selected = c("2024", "2025")` *is* restricting the data, but pressing
Clear can only restore that selection, so the button is hidden.

Passing tree-shaped choices (a nested list) to
[`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md)
raises an error — use
[`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md)
for hierarchical data.

### `phs_filter_select_tree()` — hierarchical tree-select

Use when the choice space is genuinely a tree (groups of items with
their own children) and the user should be able to expand/collapse
branches. Supports `expand_level`, `max_select`, `max_select_counter`,
and `multi_level` constraints.

``` r
phs_filter_select_tree(
  id = "geography", column = "Area", label = "Geography",
  choices = list(
    Scotland = list(
      "NHS Lothian"                   = list("Royal Infirmary of Edinburgh", "Western General Hospital", "St John's Hospital"),
      "NHS Greater Glasgow and Clyde" = list("Queen Elizabeth University Hospital", "Glasgow Royal Infirmary", "Royal Alexandra Hospital", "Stobhill Hospital")
    )
  ),
  multiple     = TRUE,
  expand_level = 1L
)
```

For labelled but non-selectable headings inside a tree (e.g. separating
“Health boards” from “GP practices” under a “Scotland” parent), wrap the
children in
[`phs_tree_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_tree_group.md):

``` r
phs_filter_select_tree(
  id = "geography", column = "Area", label = "Geography",
  choices = list(
    Scotland = list(
      phs_tree_group(label = "Health boards",
        "NHS Ayrshire and Arran", "NHS Borders"
      ),
      phs_tree_group(label = "GP Practices",
        "Surgery X", "Surgery Y", "Surgery Z"
      )
    )
  ),
  multiple = TRUE
)
```

A
[`phs_tree_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_tree_group.md)
is purely visual. Its children sit at the same depth as the group, so
the resulting filter value is still a leaf.

#### Constraining tree selection

Three parameters constrain what the user can do inside the dropdown:

``` r
phs_filter_select_tree(
  id = "boards", column = "Board", label = "NHS board",
  choices    = list(Scotland = list(...)),
  multiple    = TRUE,    # allows multiple selections
  search      = TRUE,    # in-panel search, auto-suppressed for <= 5 leaves
  max_select  = 3,       # cap selection at 3 items
  multi_level = FALSE    # default, selection may span tree levels
)
```

- `search` toggles the in-panel search box. The default `TRUE` shows it
  whenever the choice list has more than five leaves - set
  `search = FALSE` to force-hide it.
- `max_select = N` (multi-select only) blocks the (N+1)th selection and
  shows a `"X / N selected"` counter beside the trigger. Set
  `max_select_counter = FALSE` to hide the counter.
- `multi_level = TRUE` (multi-select only) constrains the live selection
  to a single tree depth. Selecting an item at a different depth clears
  the previous level and starts fresh at the new one. Combined with
  `max_select`, this enforces “N items at the same level”.
- `expand_level` (default `1L`) controls how many tree levels are
  expanded on load.

### `phs_filter_range()` — numeric range

Two linked numeric inputs. The filter is inactive when the range spans
the full declared `min`–`max`.

``` r
phs_filter_range(
  id     = "year",
  column = "Year",
  label  = "Year",
  min    = 2020, max = 2025, step = 1
)
```

### `phs_filter_range_date()` — date range

Calendar-based range picker. Inactive when the value covers the full
declared `start`–`end`.

``` r
phs_filter_range_date(
  id     = "admission_dates",
  column = "Admission_Date",
  label  = "Admission period",
  start  = "2020-01-01",
  end    = "2025-12-31"
)
```

### `phs_filter_custom()` — user-supplied UI + logic

Escape hatch for filters that don’t fit the standard types. You supply
both the UI function (receives the module namespace) and the filter
function (receives the data and current input value).

``` r
phs_filter_custom(
  id    = "high_readmissions",
  label = "High readmission rate",
  ui = function(ns) {
    shiny::checkboxInput(
      ns("high_readmissions"),
      "Show only high readmission rates (>10%)",
      value = FALSE
    )
  },
  filter_func = function(df, value) {
    if (isTRUE(value)) df[df$ReadmissionRate > 10, ] else df
  }
)
```

## Per-component opt-out

Every data component defaults to `filters = "all"` (apply every page
filter). You can override per component:

``` r
# Apply every page filter (default)
phs_table(data)
phs_table(data, filters = "all")

# Apply only named filters
phs_table(data, filters = c("board"))

# Opt out entirely — show unfiltered data
phs_table(data, filters = NULL)
```

A useful pattern: a filtered metric next to a national/unfiltered one.

``` r
phs_section("Comparison", layout = "columns",
  phs_kpi(title = "Filtered Total", data = data,
          column = "Value", calc = "sum"),
  phs_kpi(title = "National Total", data = data,
          column = "Value", calc = "sum", filters = NULL)
)
```

## Filter disclosure — the “Filtered by” caption

Below every filtered table and chart is a caption line, grouped by the
scope each filter came from, in the order it applies,
e.g. `Filtered by. All pages: Year = 2025. This page: Board = NHS Lothian. This chart: Age = 65 and over.`
A number without its filter context is easy to misread, so the caption
is how a reader confirms what shaped the data they’re looking at.

A filter meeting a component’s data ends in exactly one of three
outcomes, and the caption discloses whichever one actually happened - it
never re-derives its own opinion from a second look at the data:

| Outcome   | What happened                                                                                                   | Data       | Caption                                                                                                                                                                                                                                                                             |
|-----------|-----------------------------------------------------------------------------------------------------------------|------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `applied` | the filter narrowed the rows                                                                                    | filtered   | listed under its scope                                                                                                                                                                                                                                                              |
| `skipped` | the filter’s column is absent from this component’s data - the intended cross-dataset behaviour described above | unfiltered | disclosed under its scope as “… not applied — column "X" absent from this dataset”                                                                                                                                                                                                  |
| `failed`  | reading or applying the filter raised an unexpected error                                                       | unfiltered | disclosed under its scope as “… could not be applied”, with a filled rather than outline icon so it reads as more severe than a skipped filter, and reported to the developer console via [`dev_inform()`](https://code.publichealthscotland.scot/phsshiny/reference/dev_inform.md) |

The data a component renders and the outcome record its caption reads
come from the *same* apply step, so whenever a caption is shown, the two
can never disagree. This matters most for `failed`. It is the one case
with no other user-facing disclosure, since
[`dev_inform()`](https://code.publichealthscotland.scot/phsshiny/reference/dev_inform.md)
is silent in a deployed app. The caption text stays a fixed phrase for
`failed` rather than showing the underlying error, because that message
can be an arbitrary internal detail (e.g. a raw R error) that isn’t safe
or meaningful to show a reader.

A component declared with `filters = NULL` (opting out of page/global
filters) that *also* carries its own component-scoped
`controls = phs_control_panel(...)` still has that panel’s filters
applied to its data, and shows a caption for it under the “This chart” /
“This table” / “This card” scope - whatever the component’s `filters`
argument says. The caption always names every filter that actually
narrowed the data, at every scope it came from.

You will not normally touch this machinery directly -
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)/[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)/[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
wire it up automatically for any component that hasn’t opted out
(`filters = NULL`). The caption output is an ordinary
suspend-when-hidden output like any other in the app (Shiny pauses
recalculation for outputs the reader is not currently viewing), so
nothing about it forces a hidden page’s tables and charts to keep
recomputing every time a filter changes somewhere else in the app.

### Sharing data across components

When a table, chart and KPI on the same page are all handed the same
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
**declaration** (a small record naming a dataset and saying where its
rows come from), or the same data frame, they share one filtered result
per page per session rather than each component filtering its own copy.
A
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
card has less room than a table or chart, so its caption is a shorter,
bounded version of the same disclosure - “Filtered by: Year: 2021 –
2024” rather than a longer list - built from the same outcome record
described above, so it can never say something the table and chart
caption would disagree with.

## App-level global controls

Filters declared at the app level via `global_controls` appear on every
page’s control panel and share state as the user navigates. This is how
you build a cross-cutting filter (e.g. NHS Board) that every dashboard
tab respects.

``` r
phs_app(
  type  = "publication",
  title = "Activity",
  home_page = phs_home_page(...),
  global_controls = list(
    phs_filter_select("region", column = "Region", label = "Region",
                      choices = c("North", "South"), multiple = TRUE,
                      all_option = "All regions")
  ),
  pages = list(
    phs_page("Summary", ...),   # "region" filter appears here
    phs_page("Detail",  ...)    # …and here, with shared state
  )
)
```

### Smart-default control panels

`phs_page(controls = NULL)` (the default) renders an implicit control
panel **only when globals exist**. Pages without their own filters
inherit the globals with no extra code.

Pass `controls = FALSE` to suppress the panel on a specific page. A
warning will be shown at build time if the page still contains filtered
data components. This is required because users will see data that is
filtered from something they cannot see or control on the current page.

## Scopes - page vs component

Filters apply at three nested scopes. Global controls reach every page,
page controls reach every component on their page, and component
controls reach only the component they are attached to.

``` mermaid
flowchart TB
  subgraph G["Global controls (phs_app global_controls)"]
    subgraph P["Page controls (phs_page controls)"]
      subgraph Cm["Component controls (phs_table / phs_chart / phs_kpi)"]
        X["a single component"]
      end
    end
  end
```

A control panel defaults to `scope = "page"`, meaning its filters apply
to every filter-respecting component on the page, and render as a group
in the page’s filter sidebar. You can also attach a component-scoped
panel directly to a single
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
/
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
/
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
via `controls = phs_control_panel(...)` - those filters only affect that
component, and render as a toolbar in its card rather than in the
sidebar.

## Switches

[`phs_switch()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_switch.md)
lives in the same panel as filters but toggles a display mode
(e.g. “Counts” vs “Rates”) rather than filtering rows. It renders as a
segmented button group and is excluded from reset/apply logic. This is
distinct from a filter, because it changes the input from one type to
another but the number of records stays the same.

``` r
phs_control_panel(
  phs_filter_select(...),
  phs_switch("metric", "View by",
             choices = c("Counts" = "counts", "Rates" = "rates"))
)

# Read the current value inside a render function:
#   phs_get_switch_value(session, "metric")
```

## Reading filter state in custom code (advanced)

Most apps never need this section. The whole point of the filter system
is that tables, charts, and KPIs receive filtered data automatically.
You only reach for these helpers when you step outside the declarative
descriptors and write your own UI or server logic with
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
and you need to know what the user has selected.

There are two levels, and almost all custom code wants the first.

**The basic helpers.** Inside a
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
server, read the current selections and the filtered data directly:

``` r
server <- function(input, output, session) {
  # A snapshot of every active filter on this page.
  filters <- phs_get_active_filters(session, page_id = "my_page")
  # Returns: list(board = "NHS Lothian", year = c(2021, 2024))

  # The value of a single switch.
  view <- phs_get_switch_value("metric", default = "counts")
}
```

**The selection model (developer layer).** Underneath the helpers, every
filter and switch writes to a typed “slot” in a small layer over the
session’s reactive store. This is what keeps the filter inputs, the
control panel, and the bound components in sync. The framework uses this
internally and it’s where any future features will hook in. It is
exposed for people developing or extending the package rather than for
everyday app building.

``` r
# Lower-level slot access, normally only needed inside the framework.
board <- read_selection("global_filter_board")
on_selection_change("global_filter_board", function(value) {
  message("Board changed to: ", paste(value, collapse = ", "))
})
set_selection("global_filter_board", "NHS Lothian")
```

If you find yourself reaching for the selection model in what you think
is a standard app, it should be something the declarative descriptors
can do instead.
