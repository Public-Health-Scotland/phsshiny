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
[`vignette("app-types")`](https://code.publichealthscotland.scot/phsshiny/articles/app-types.md)),
the content descriptors are added in the following structure:

    phs_page() / phs_dashboard()
      ├── phs_section()
      │     ├── phs_kpi()
      │     ├── phs_table()
      │     ├── phs_chart()
      │     ├── phs_text()
      │     └── phs_custom()
      └── phs_control_panel()              (attached via `controls = ...`)
            ├── phs_filter_select()        (flat, with optional visual grouping and search)
            ├── phs_filter_select_tree()   (hierarchical - uses `phs_tree_group()`)
            ├── phs_filter_range()
            ├── phs_filter_range_date()
            ├── phs_filter_custom()
            └── phs_switch()

    phs_topic()
      ├── phs_page()
      └── phs_dashboard()

[`phs_tree_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_tree_group.md)
is a non-selectable label inside the `choices` argument of
[`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md)
(or
[`phs_input_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_tree.md)
in form contexts). It lets you split a branch’s children into named
groups (e.g. “Health Boards” and “GP Practices” under a “Scotland”
parent). See
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md)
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
  "Summary",                   # Title shown in the tab
  phs_text("Overview of..."),  # Child content (any number of children)
  icon = "house",              # Optional Bootstrap icon name
  id = "overview",             # Optional custom ID
  subtitle = NULL,             # Optional short context line under the main heading
  toc = FALSE,                 # TRUE to render the left-column contents list
  controls = NULL              # Optional phs_control_panel(...)
)
```

**Key points:**

- The `title` is the only required field, used as the label in the
  navbar.
- Children can be
  [`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md)
  objects or leaf descriptors directly.
- `icon` uses [Bootstrap Icons](https://icons.getbootstrap.com/) names.
- `id` must start with a letter, including only letters, numbers, or
  hyphens. If `id` is not specified, one is generated from the title
  (e.g. `"Quick glance"` → `"quick-glance"`).
- `toc = TRUE` adds a left-column anchor list of the page’s top-level
  sections. See
  [`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md)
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
  [`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
  with `id = "home"` and `icon = "house"`
- Required for publications, and optional for data explorers
- Accepts a custom `title` (default: `"Home"`)

### `phs_dashboard()` — grid dashboard page

A
[`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md)
slots into the navbar in the same way as a
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md),
but wraps its sections in a grid so each section can place itself by
`width`. Used for intelligence dashboards where lots of data points are
necessary to be viewed at once using multiple related visualisations.

``` r
phs_dashboard(
  "Surveillance", icon = "heart-pulse",
  phs_section("Headline KPIs", layout = "columns", columns = 3,
    phs_kpi(title = "Admissions", value = 12402),
    phs_kpi(title = "Mortality / 100k", value = 146),
    phs_kpi(title = "Average stay (days)", value = 4.8)
  ),
  phs_section("Trend over time", width = "two-thirds",
    phs_chart(...)
  ),
  phs_section("By age band", width = "third",
    phs_chart(...)
  )
)
```

**Key points:**

- `width` accepts a named fraction (`"full"`, `"three-quarters"`,
  `"two-thirds"`, `"half"`, `"third"`, `"quarter"`) or an integer 1–12.
- On narrow screens every section collapses to full width, so dashboards
  remain usable on small viewports.
- [`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md)
  works in any app type. It is most at home in a
  [`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md),
  but a
  [`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
  can use it too.
- A dashboard does not render a table of contents.

### `phs_topic()` — a dropdown grouping of pages

``` r
phs_topic("[Topic] uptake", icon = "shield-plus",
  phs_page("Group A",
    phs_section("Overview", phs_kpi(title = "Uptake", value = "94.2%"))
  ),
  phs_page("Group B",
    phs_section("Overview", phs_kpi(title = "Uptake", value = "72.1%"))
  )
)
```

**Key points:**

- Groups related pages under a single navbar dropdown
- Child page ids join with `__` (`"vaccination-uptake__mmr"`), while the
  URL route joins with `/` (`#/vaccination-uptake/mmr`). The id is used
  for Shiny namespacing so it never contains a `/`.
- Useful for organising many pages without cluttering the main
  navigation

## Layout

### `phs_section()` — a grouped block of content

``` r
phs_section(

  "Key Findings",              # Section heading
  phs_kpi(title = "Cases", value = 1234),      # Child content
  phs_kpi(title = "Rate", value = 45.2),       # More child content
  layout = "columns",          # "rows", "columns", or "grid"
  columns = 3                  # Number of columns (1-4)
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
# The common case: the card computes its number from data
phs_kpi(
  cases,                       # The data, always first
  column = "n",                # The column to aggregate
  calc = "sum",                # sum, mean, median, count, max or min
  title = "New cases",         # Required label
  subtitle = "per 100,000",    # Optional subtitle
  icon = "activity"            # Optional Bootstrap icon
)

# A static card, for a number that is not computed
phs_kpi(
  title = "New cases",
  value = 35000,
  subtitle = "per 100,000",
  trend = "+2.1%",             # Shown as written, arrow from the leading sign
  trend_val = "negative",      # What an increase means: positive, negative, neutral
  icon = "activity"
)
```

**Key points:**

- `value` can be numeric or character (e.g., `"4.2 weeks"`)

### `phs_table()` — an interactive data table

``` r
phs_table(
  my_dataframe,                # data.frame or function returning data.frame
  caption = "Table 1: Data",   # Optional caption
  download = TRUE,             # Show a Download button that opens the download dialog
  page_length = 10,            # Rows per page
  metadata = list(...)         # Optional metadata for the about data page
)
```

**Key points:**

- `data` accepts a `data.frame` directly or a **function** that returns
  one (for reactive data that changes based on user filters)
- `download = TRUE` adds a Download button that opens the download
  dialog, where a reader chooses CSV or Excel, the rows and the file
  name. `download_all_rows = TRUE` also offers every row before
  filtering.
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
  rates,                        # The data, always first
  function(data) {              # The function that draws it, always second
    ggplot2::ggplot(data, ggplot2::aes(year, rate)) +
      ggplot2::geom_line()
  },
  title = "Trend",              # Optional card title
  alt_text = "Line chart ...",  # Alt text
  engine = "plot",              # "plot" or "plotly"
  show_data_tab = TRUE,         # Shows a data tab
  download = TRUE,              # Allows downloading of the chart and data
  height = "400px"              # CSS height
)
```

**Key points:**

- `data` comes first and is required, the same as
  [`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
  and
  [`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md).
  Declaring it is what lets filters, the data tab and the download all
  see the same data. A visual with no data of its own belongs in
  [`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
- The drawing function receives the filtered data as its first argument,
  so the parameter can be called anything: `function(data)`,
  `function(d)` and `\(df)` are all equivalent
- `alt_text` is required, because a chart without a description fails
  WCAG 2.2 AA. Pass `alt_text = NA` for a purely decorative chart
- `engine = "plot"` uses base R or ggplot2, `engine = "plotly"` uses
  plotly (requires the `plotly` package)
- `show_data_tab` is recommended for accessibility as well as
  consistency

### `phs_text()` — markdown text block

``` r
# Inline markdown
phs_text("Some **bold** text and a [link](https://www.phs.scot).")

# From a markdown file
phs_text_file("methodology.md")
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

## Declaring data

Every example above passes a plain data frame as `data`, and that keeps
working exactly as shown. When several components on a page show the
same dataset, name it once with
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
instead of repeating the frame, and hand the result to each component in
place of the frame.

``` r
adm <- phs_data("Admissions", "data/admissions.parquet")

phs_kpi(adm, column = "n", calc = "sum", title = "Admissions")
phs_table(adm, caption = "Admissions by board")
phs_chart(adm, function(data) ggplot2::ggplot(data, ggplot2::aes(Year, n)) + ggplot2::geom_line(),
          alt_text = "Admissions by year")
```

A
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
object is a **declaration** (a small record naming a dataset and saying
where its rows come from), not the data itself.
`"data/admissions.parquet"` here is the declaration’s **origin** (where
the declaration’s rows are read from): a file path, a plain data frame,
a zero-argument function returning one, or
[`phs_pin_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_pin_source.md)
for a pin on a pins board. Whichever origin is used, the rows behind it
are read once for the whole application process, and every session that
opens the page shares that one read rather than each session reading its
own copy. Components that are handed the same declaration, or the same
data frame, also share one filtered result per page per session, so
applying a filter narrows the data once rather than once per component.

[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
also accepts a declaration in its `data` argument. The framework does
not read it there, because a
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
server body reads its own data through
[`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md),
but naming the declaration is what makes that dataset show up in the
application’s data registry alongside every other dataset the
application declares.

## Nesting example

Here is a complete app demonstrating home page, topics, and content
types:

``` r
app <- phs_publication(
  title = "Health topic",

  home_page = phs_home_page(
    phs_section("Key findings", layout = "columns",
      phs_kpi(title = "Group A", value = 0.942, format = "percent",
              trend = "+0.3%", trend_val = "positive"),
      phs_kpi(title = "Group B", value = 0.721, format = "percent",
              trend = "-1.2%", trend_val = "positive")
    )
  ),

  pages = list(
    phs_topic("Uptake", icon = "shield-plus",
      phs_page("Group A",
        phs_section("Overview", phs_kpi(title = "Uptake", value = "94.2%"))
      ),
      phs_page("Group B",
        phs_section("Overview", phs_kpi(title = "Uptake", value = "72.1%"))
      )
    ),
    phs_page("Data",
      phs_section("Full Data",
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
[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
with filter descriptors. Filters automatically bind to data components
(tables, charts, KPIs) on the page:

``` r
phs_page("Dashboard",
  controls = phs_control_panel(
    phs_filter_select("board", column = "Board",
      label = "NHS Board",
      choices = c(...)),
    phs_filter_range("year", column = "Year",
      label = "Year", min = 2021, max = 2025)
  ),
  phs_section("Data",
    phs_table(my_data),                    # Filtered automatically
    phs_table(my_data, filters = NULL)     # Unfiltered
  )
)
```

See
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md)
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
page <- phs_page("Summary", phs_text("Hello"), phs_kpi(title = "X", value = 1))
print(page)
#> <phs_page> 'Summary' [2 children]
```
