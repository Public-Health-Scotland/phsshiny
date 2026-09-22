# Customisation

## Configuration system

See
[`vignette("configuration")`](https://code.publichealthscotland.scot/phsshiny/articles/configuration.md)
for how the layers combine and for the full list of keys, their
defaults, and what reads them.

### Disabling compliance and about pages

By default, accessibility statement, privacy notice, and about pages are
generated automatically. You can disable any of them:

``` r
app <- phs_publication(
  title = "My publication",
  home_page = phs_home_page(phs_text("Welcome")),
  pages = list(...),
  config = list(
    compliance = list(
      accessibility_statement = list(enabled = FALSE),
      privacy_notice = list(enabled = FALSE),
      about_app = list(enabled = FALSE),
      about_data = list(enabled = FALSE),
      about_statistics = list(enabled = FALSE)
    )
  )
)
```

### Customising compliance content

You can change the accessibility contact email and compliance level:

``` r
app <- phs_publication(
  title = "My publication",
  home_page = phs_home_page(phs_text("Welcome")),
  pages = list(...),
  config = list(
    compliance = list(
      accessibility_statement = list(
        enabled = TRUE,
        contact_email = "phs.accessibility@phs.scot",
        compliance_status = "partial"
      )
    )
  )
)
```

### Using a YAML configuration file

For complex configuration, you can use a YAML file:

``` yaml
# config.yml
default:
  compliance:
    accessibility_statement:
      enabled: true
      contact_email: phs.accessibility@phs.scot
      compliance_status: fully
    privacy_notice:
      enabled: true
    about_app:
      enabled: true
    about_data:
      enabled: true
    about_statistics:
      enabled: false
```

``` r
app <- phs_publication(
  title = "My publication",
  home_page = phs_home_page(phs_text("Welcome")),
  pages = list(...),
  config = "config.yml"
)
```

## Theme mode

The light/dark/auto theme toggle is enabled by default. The user’s
preference is stored in the browser (localStorage) and persists across
sessions.

### Disabling theme mode

``` r
app <- phs_publication(
  title = "My publication",
  home_page = phs_home_page(phs_text("Welcome")),
  pages = list(...),
  theme_mode = FALSE
)
```

### Reading the current theme mode in server code

If you need to react to theme changes in custom content:

``` r
phs_custom(
  ui = shiny::plotOutput("my_plot"),
  server = function(input, output, session) {
    output$my_plot <- shiny::renderPlot({
      mode <- phs_get_theme_mode(input)
      bg <- if (mode == "dark") "#1a1a2e" else "white"
      fg <- if (mode == "dark") "white" else "black"
      plot(1:10, col = fg, bg = bg, pch = 19)
    })
  }
)
```

## Metadata

Metadata serves two purposes: it populates the footer and feeds into
auto-generated about and compliance pages.

``` r
app <- phs_publication(
  title = "My publication",
  home_page = phs_home_page(phs_text("Welcome")),
  pages = list(...),
  metadata = list(
    description = "Annual report on [topic] activity in Scotland.",
    contact = list(
      name = "[Topic] team",
      email = "phs.topic@phs.scot"
    ),
    publication_date = "2026-01-01",
    next_update = "2027-01-01",
    data_sources = c(...),
    data_updated = "2025-12-31",
    update_frequency = "Annual",
    statistics_description = "Rates are age-sex standardised using ESP 2013."
  )
)
```

### What metadata drives

| Metadata field           | Used by                     |
|--------------------------|-----------------------------|
| `description`            | About this app page         |
| `contact`                | About this app page, footer |
| `publication_date`       | Footer                      |
| `next_update`            | Footer                      |
| `data_sources`           | About the data page         |
| `data_updated`           | About the data page         |
| `update_frequency`       | About the data page         |
| `statistics_description` | About the statistics page   |

### Table-level metadata

Each
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
can carry metadata that feeds into the auto-generated “About the data”
page:

``` r
phs_table(
  my_data,
  caption = "Admissions by board",
  metadata = list(
    source = "[Topic] data",
    coverage = "Scotland",
    date_range = "2020-2025",
    notes = "Excludes day cases"
  )
)
```

When `about_data` is enabled in config (the default), the framework
scans all tables for metadata and generates a structured data page.

## Custom content

The
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
descriptor is an escape hatch for content that doesn’t fit the standard
descriptors. Use it when you need:

- Custom Shiny inputs/outputs
- Complex interactive visualisations
- Embedded third-party widgets

``` r
phs_page(
  "Advanced",
  phs_section(
    "Custom widget",
    phs_custom(
      ui = shiny::tagList(
        shiny::selectInput("dataset", "Dataset",
          choices = c("mtcars", "iris", "diamonds")
        ),
        shiny::verbatimTextOutput("summary_output")
      ),
      server = function(input, output, session) {
        output$summary_output <- shiny::renderPrint({
          data <- switch(input$dataset,
            "mtcars" = mtcars,
            "iris" = iris,
            "diamonds" = ggplot2::diamonds
          )
          summary(data)
        })
      }
    )
  )
)
```

## Section layouts

Sections support three layout modes:

### Flow (default)

Children stack vertically, full width:

``` r
phs_section("Analysis",
  layout = "rows",
  phs_text("Paragraph one."),
  phs_chart(admissions, function(data) plot(data), alt_text = "Trend in admissions"),
  phs_text("Paragraph two.")
)
```

### Columns

Children arranged in equal-width columns (1-4):

``` r
phs_section("KPIs",
  layout = "columns",
  columns = 3,
  phs_kpi(title = "A", value = 100),
  phs_kpi(title = "B", value = 200),
  phs_kpi(title = "C", value = 300)
)
```

### Grid

Children arranged in a responsive grid that wraps:

``` r
phs_section("Cards",
  layout = "grid",
  columns = 2,
  phs_kpi(title = "Metric 1", value = 100),
  phs_kpi(title = "Metric 2", value = 200),
  phs_kpi(title = "Metric 3", value = 300),
  phs_kpi(title = "Metric 4", value = 400)
)
```
