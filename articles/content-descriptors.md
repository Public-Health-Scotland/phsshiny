# Content descriptors

## What are content descriptors?

Content descriptors are the components that are added to applications.
They are created as simple R objects that describe **what** to display,
not **how** to display it. They are plain data with no Shiny knowledge
required. The package handles all rendering, layout, and interactivity.

All descriptors inherit from the `phs_content` S3 class and can be
nested to build complex page layouts.

### Hierarchy

Inside one of the app types (see
[`vignette("app-types")`](https://public-health-scotland.github.io/phsshiny/articles/app-types.md)),
the content descriptors are added in the following structure:

    phs_page() / phs_dashboard()
      ├── phs_section()
      │     ├── phs_kpi()
      │     ├── phs_table()
      │     ├── phs_chart()
      │     ├── phs_text()
      │     └── phs_custom()
      └── phs_control_panel()              (attached via `controls = ...`)
            ├── phs_filter_select()        (flat, with optional visual grouping)
            ├── phs_filter_select_tree()   (hierarchical - uses `phs_tree_group()`)
            ├── phs_filter_select_search() (type-ahead combobox)
            ├── phs_filter_range()
            ├── phs_filter_range_date()
            ├── phs_filter_custom()
            └── phs_switch()

    phs_topic()
      ├── phs_page()
      └── phs_dashboard()

[`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)
is a non-selectable label inside the `choices` argument of
[`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md)
(or
[`phs_input_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select_tree.md)
in form contexts). It lets you split a branch’s children into named
groups (e.g. “Health Boards” and “GP Practices” under a “Scotland”
parent). See
[`vignette("filters-and-interactivity")`](https://public-health-scotland.github.io/phsshiny/articles/filters-and-interactivity.md)
for examples.

``` mermaid
flowchart TB
  App["phs_app() / phs_publication() / phs_data_explorer()"]
  App --> Page["phs_page() / phs_dashboard() / phs_topic()"]
  Page --> Sec["phs_section()"]
  Page -. "controls =" .-> CP["phs_control_panel()"]
  Sec --> Leaf["phs_kpi() / phs_table() / phs_chart()<br/>phs_text() / phs_custom()"]
  CP --> Filt["phs_filter_*() / phs_switch()"]
```

Following from the app types, apps contain:

- Topics as optionial containers for pages, displayed as a navbar
  dropdown.
- Pages as the top-level navigation items.
- Pages contain sections (or leaf content directly).
- Sections contain components (leaf content items).

The components (leaf content items) can generally be controlled using
filter and switch descriptors. These are attached via
`controls = phs_control_panel()`, at the app, page, or component level.

## Pages

### `phs_page()` - a tab in the dashboard

``` r
phs_page(
  "Summary", # Title shown in the tab
  phs_text("Overview of..."), # Child content (any number of children)
  icon = "house", # Optional Bootstrap icon name
  id = "overview", # Optional custom ID
  subtitle = NULL, # Optional short context line under the main heading
  toc = FALSE, # TRUE to render the right-column TOC sidebar
  controls = NULL # Optional phs_control_panel(...)
)
```

**Key points:**

- The `title` is the only required field, used as the label in the
  navbar.
- Children can be
  [`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md)
  objects or leaf descriptors directly.
- `icon` uses [Bootstrap Icons](https://icons.getbootstrap.com/) names.
- `id` must start with a letter, including only letters, numbers, or
  hyphens. If `id` is not specified, one is generated from the title
  (e.g. `"Quick glance"` → `"quick-glance"`).
- `toc = TRUE` adds a right-column anchor list of the page’s top-level
  sections. See
  [`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md)
  below.
- Pass `controls = FALSE` to suppress the implicit panel a page would
  otherwise inherit from app-level `global_controls`.

#### `phs_home_page()`

``` r
phs_home_page(
  phs_section(...)
)
```

**Key points:**

- Convenience wrapper for
  [`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md)
  with `id = "home"` and `icon = "house"`
- Required for publications, and optional for data explorers
- Accepts a custom `title` (default: `"Home"`)

### `phs_dashboard()` — grid dashboard page

A
[`phs_dashboard()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dashboard.md)
slots into the navbar in the same way as a
[`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md),
but wraps its sections in a grid so each section can place itself by
`width`. Used for intelligence dashboards where lots of data points are
necessary to be viewed at once using multiple related visualisations.

``` r
phs_dashboard(
  "Surveillance",
  icon = "heart-pulse",
  phs_section("Headline KPIs",
    layout = "columns", columns = 3,
    phs_kpi("Admissions", 12402),
    phs_kpi("Mortality / 100k", 146),
    phs_kpi("Average stay (days)", 4.8)
  ),
  phs_section("Trend over time",
    width = "two-thirds",
    phs_chart(...)
  ),
  phs_section("By age band",
    width = "third",
    phs_chart(...)
  )
)
```

**Key points:**

- `width` accepts a named fraction (`"full"`, `"three-quarters"`,
  `"two-thirds"`, `"half"`, `"third"`, `"quarter"`) or an integer 1–12.
- On narrow screens every section collapses to full width, so dashboards
  remain usable on small viewports.
- [`phs_dashboard()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dashboard.md)
  works in any app type. It is most at home in a
  [`phs_data_explorer()`](https://public-health-scotland.github.io/phsshiny/reference/phs_data_explorer.md),
  but a
  [`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md)
  can use it too.
- A dashboard does not render a table of contents.

### `phs_topic()` — a dropdown grouping of pages

``` r
phs_topic("[Topic] uptake",
  icon = "shield-plus",
  phs_page(
    "Group A",
    phs_section("Overview", phs_kpi("Uptake", "94.2%"))
  ),
  phs_page(
    "Group B",
    phs_section("Overview", phs_kpi("Uptake", "72.1%"))
  )
)
```

**Key points:**

- Groups related pages under a single navbar dropdown
- Child page IDs are hierarchical: `"vaccination-uptake/mmr"`,
  `"vaccination-uptake/flu"`
- Useful for organising many pages without cluttering the main
  navigation

## Layout

### `phs_section()` — a grouped block of content

``` r
phs_section(
  "Key Findings", # Section heading
  phs_kpi("Cases", 1234), # Child content
  phs_kpi("Rate", 45.2), # More child content
  layout = "columns", # "rows", "columns", or "grid"
  columns = 3 # Number of columns (1-4)
)
```

**Layouts:**

| Layout      | Description                               |
|-------------|-------------------------------------------|
| `"rows"`    | Default. Children stack vertically.       |
| `"columns"` | Children arranged in equal-width columns. |
| `"grid"`    | Children arranged in a responsive grid.   |

## Components

### `phs_kpi()` — a key performance indicator card

``` r
phs_kpi(
  "New Cases", # Title
  35000, # Value (number or string)
  subtitle = "per 100,000", # Optional subtitle
  trend = "+2.1%", # Optional trend text
  trend_direction = "up", # "up", "down", or "neutral"
  icon = "activity", # Optional Bootstrap icon
  theme = "primary" # "primary", "success", "danger", "info", "warning"
)
```

**Key points:**

- `value` can be numeric or character (e.g., `"4.2 weeks"`)

### `phs_table()` — an interactive data table

``` r
phs_table(
  my_dataframe, # data.frame or function returning data.frame
  caption = "Table 1: Data", # Optional caption
  download = TRUE, # Show CSV/Excel download buttons
  page_length = 10, # Rows per page
  metadata = list(...) # Optional metadata for the about data page
)
```

**Key points:**

- `data` accepts a `data.frame` directly or a **function** that returns
  one (for reactive data that changes based on user filters)
- `download = TRUE` adds CSV and Excel export buttons via the DT Buttons
  extension
- `metadata` feeds into the auto-generated “About the data” page

#### Reactive tables

For data that depends on user inputs (e.g., in a data explorer):

``` r
phs_table(
  function() {
    # This function is called reactively
    subset(my_data, Board == input$selected_board)
  },
  caption = "Filtered data"
)
```

### `phs_chart()` — a plot or visualisation

``` r
phs_chart(
  render_func = function() {
    ggplot2::ggplot(data, ggplot2::aes(year, rate)) +
      ggplot2::geom_line()
  },
  title = "Trend", # Optional card title
  alt_text = "Line chart ...", # Alt text
  type = "plot", # "plot" or "plotly"
  show_data_tab = TRUE, # Shows a data tab
  download = TRUE, # Allows downloading of the chart and data
  height = "400px" # CSS height
)
```

**Key points:**

- `render_func` must be a **function** that produces the plot
- `alt_text` must always be provided for accessibility
- `type = "plot"` uses base R / ggplot2; `type = "plotly"` uses plotly
  (requires the `plotly` package)
- `show_data_tab()` is recommended for accessibility as well as
  consistency

### `phs_text()` — markdown text block

``` r
# Inline markdown
phs_text("Some **bold** text and a [link](https://www.phs.scot).")

# From a markdown file
phs_text("methodology.md")
```

**Key points:**

- Strings ending in `.md`, `.markdown`, or `.Rmd` are treated as file
  paths
- All other strings are treated as inline Markdown
- Files are read and rendered at app build time

### `phs_custom()` — an escape hatch for standard Shiny code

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

**Key points:**

- `ui` can be any Shiny tag or tag list
- `server` is an optional function with the standard
  `(input, output, session)` signature
- Use this sparingly — it bypasses the descriptor system and while
  styling is applied where possible, not all features will apply. Where
  a feature is missing or doesn’t work as expected, this could be used
  as an interim approach while you [raise an
  issue](https://github.com/Public-Health-Scotland/phsshiny/issues/new/choose)
  on the package.

## Nesting example

Here is a complete app demonstrating home page, topics, and content
types:

``` r
app <- phs_publication(
  title = "Health topic",
  home_page = phs_home_page(
    phs_section("Key findings",
      layout = "columns",
      phs_kpi("Group A", "94.2%", trend = "+0.3%", theme = "success"),
      phs_kpi("Group B", "72.1%", trend = "-1.2%", theme = "warning")
    )
  ),
  pages = list(
    phs_topic("Uptake",
      icon = "shield-plus",
      phs_page(
        "Group A",
        phs_section("Overview", phs_kpi("Uptake", "94.2%"))
      ),
      phs_page(
        "Group B",
        phs_section("Overview", phs_kpi("Uptake", "72.1%"))
      )
    ),
    phs_page(
      "Data",
      phs_section(
        "Full Data",
        phs_table(
          mtcars[1:10, ],
          caption = "Trend Data",
          metadata = list(source = "Topic dataset")
        )
      )
    )
  ),
  metadata = list(
    description = "Health topic report.",
    contact = list(email = "phs.topic@phs.scot")
  )
)
```

## Filtering and interactivity

Pages can include a
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md)
with filter descriptors. Filters automatically bind to data components
(tables, charts, KPIs) on the page:

``` r
phs_page("Dashboard",
  controls = phs_control_panel(
    phs_filter_select("board",
      column = "Board",
      label = "NHS Board",
      choices = c(...)
    ),
    phs_filter_range("year",
      column = "Year",
      label = "Year", min = 2021, max = 2025
    )
  ),
  phs_section(
    "Data",
    phs_table(my_data), # Filtered automatically
    phs_table(my_data, filters = NULL) # Unfiltered
  )
)
```

See
[`vignette("filters-and-interactivity")`](https://public-health-scotland.github.io/phsshiny/articles/filters-and-interactivity.md)
for the complete guide.

## Printing descriptors

Because descriptors are inert data, not running UI, you can build one
and look at it before any app exists. Every descriptor has a
[`print()`](https://rdrr.io/r/base/print.html) method that shows its
type, title, and child count. This is useful when you are composing a
page in pieces, debugging why a section is empty, or checking in the
console that a helper function returned the descriptor you expected. It
saves launching the whole app just to confirm the structure is right.

``` r
library(phsshiny)
page <- phs_page("Summary", phs_text("Hello"), phs_kpi("X", 1))
print(page)
#> <phs_page> 'Summary' [2 children]
```
