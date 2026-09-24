# App types

## Overview

There are two application templates currently available in the package.
They all share the same engine, building on
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md).
They all take the same content descriptors, the same filter and control
system, the same PHS branding, the same metadata, and the same theme
mode support.

The template sets conventions and defaults, ensuring the varied
compliance requirements are covered, it doesn’t define capabilities.

| Feature                     | Publication                                                                                                              | Data explorer                                                                                           |
|-----------------------------|--------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------|
| **Primary purpose**         | Present data with a narrative                                                                                            | Explore data interactively                                                                              |
| **Home page**               | Required                                                                                                                 | Optional                                                                                                |
| **Home-page header**        | Publication header (eyebrow, accreditation mark, meta strip)                                                             | Standard page header                                                                                    |
| **Filter / control panels** | Fully supported (global or per page)                                                                                     | Fully supported (global or per page)                                                                    |
| Entry function              | [`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md) or a subtype wrapper | [`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md) |
| Typical use                 | Statistical releases, reports                                                                                            | Interactive dashboards, MI tools                                                                        |

The data explorer type is intentionally minimal at this stage. In
practice it behaves like a publication that makes the home page optional
and omits the publication-specific home-page header. More distinct
behaviour will be developed over time.

## Publication template

Publications are the standard format for PHS statistical releases. They
present content in a structured, multi-page layout with a publication
home-page header. Filters, downloads, and interactive components all
work as designed, so a publication can be interactive provided the
layout and content is structured to meet the user needs.

``` r
app <- phs_publication(
  title = "[Topic] incidence in Scotland",
  subtitle = "[Topic description]",

  home_page = phs_home_page(
    phs_section("Key findings", layout = "columns",
      phs_kpi(title = "[Type] new cases", value = 20000, trend = "+2.0%"),
      phs_kpi(title = "[Type] new cases", value = 12000, trend = "+0.1%"),
      phs_kpi(title = "Mortality", value = 5000, trend = "-0.5%")
    ),
    phs_section("Overview",
      phs_text("[Topic] incidence has risen slightly.")
    )
  ),

  pages = list(
    phs_page("Data",
      phs_section("Tables",
        phs_table(cancer_data,
          caption = "[Topic] incidence by type",
          metadata = list(source = "[Topic data]")
        )
      )
    )
  ),

  metadata = list(
    description = "Annual statistics on [topic] incidence in Scotland.",
    contact = list(
      name = "[Topic] team",
      email = "phs.topic@phs.scot"
    ),
    publication_date = "2026-01-01",
    next_update = "2027-01-01",
    data_sources = c("[Topic data]", "[Other data]")
  )
)
```

A publication can carry filters in exactly the same way as a data
explorer, either app-wide through `global_controls`, per page through
`controls`, or connected directly to components. See
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md).

### Publication subtypes

PHS publications fall into regulatory categories. There are three thin
wrappers around
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
that fix the publication type and apply any matching accreditation mark
or details. Each wrapper refuses a custom `metadata$publication_type`.

| Wrapper                                                                                                                         | Fixed type                         | Mark            | Default banner                                     |
|---------------------------------------------------------------------------------------------------------------------------------|------------------------------------|-----------------|----------------------------------------------------|
| [`phs_accredited_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accredited_official_stats.md) | Accredited official statistics     | OSR badge image | None                                               |
| [`phs_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats.md)                       | Official statistics                | Header label    | None                                               |
| [`phs_official_stats_in_dev()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats_in_dev.md)         | Official statistics in development | Header label    | Development banner, auto-injected and overrideable |

``` r
app <- phs_accredited_official_stats(
  title    = "[Topic] incidence in Scotland",
  subtitle = "[Topic description]",
  home_page = phs_home_page(...),
  pages     = list(...)
)
```

The wrapper functions are designed to add additional compliance coverage
but act in the same way as
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md).
Where any reporting type does not map to one of the three wrappers,
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
should be used directly, supplying your own `metadata$publication_type`.

### What the framework adds

- Navbar with PHS logo, title, and subtitle.
- Distinct home page with metadata included in the header as the first
  tab.
- An “About” menu containing the about-app, about-data, accessibility,
  and privacy pages that are enabled and metadata supplied for.
- Theme toggle (light, dark, auto) in the “More” dropdown.
- Footer with contact details, publication dates, and compliance links.
- Accessibility across and within components, including skip-to-content
  link for keyboard navigation.

See
[`vignette("metadata-and-compliance")`](https://code.publichealthscotland.scot/phsshiny/articles/metadata-and-compliance.md)
for how metadata feeds these pages.

## Data explorer template

Data explorers are aimed to cover the need for interactive data tools.
The only structural difference from a publication is that the home page
is optional and the publication home-page header is not rendered.
Filters are available and declared in the same way through
`global_controls` to be shared across every page, or per page /
component through `controls`.

``` r
app <- phs_data_explorer(
  title = "[Topic] activity explorer",

  global_controls = list(
    phs_filter_select("board",
      column = "Board", 
      label = "NHS Board",
      choices = c(...),
      multiple = TRUE, 
      all_option = "NHS Scotland"
    ),
    phs_filter_range_date("dates",
      column = "Date", 
      label = "Date range",
      start = "2020-01-01", 
      end = "2025-12-31"
    ),
    phs_filter_range("age_group",
      column = "Age", 
      label = "Age group",
      min = 0, max = 90, step = 5
    )
  ),

  pages = list(
    phs_page("Summary",
      phs_section("KPIs", layout = "columns",
        phs_kpi(title = "Admissions", data = activity_data,
                column = "Admissions", calc = "sum"),
        phs_kpi(title = "Bed days", data = activity_data,
                column = "BedDays", calc = "sum")
      )
    ),
    phs_page("Data",
      phs_section("Activity",
        # Filters apply automatically to phs_table / phs_chart / phs_kpi.
        phs_table(activity_data, caption = "Filtered activity data")
      )
    )
  ),

  metadata = list(
    description = "Interactive tool for exploring [topic] activity data.",
    contact = list(email = "phs.topic@phs.scot")
  )
)
```

### Dashboard pages

Any app type can use
[`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md)
in place of
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
for an intelligence-style layout. Where a page stacks its sections in a
single reading column, a dashboard places them on a responsive grid, and
each section sets its own width through the `width` argument on
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md).

``` r
phs_data_explorer(
  title = "Cardiovascular surveillance",
  pages = list(
    phs_dashboard("Overview",
      phs_section("Headline KPIs", layout = "columns", columns = 4,
        phs_kpi(title = "Admissions", value = 12402),
        phs_kpi(title = "Mortality", value = 146),
        phs_kpi(title = "Mean stay (d)", value = 4.8),
        phs_kpi(title = "Beds occupied", value = "82%")
      ),
      phs_section("Trend",   width = "two-thirds", phs_chart(...)),
      phs_section("By age",  width = "third",     phs_chart(...))
    )
  )
)
```

Dashboards and pages can be mixed freely within either app type. The
package does not enforce strict separation. See
[`vignette("content-descriptors")`](https://code.publichealthscotland.scot/phsshiny/articles/content-descriptors.md)
for the full dashboard reference.

### Per-page controls

``` r
app <- phs_data_explorer(
  title = "My explorer",
  global_controls = list(...),              # Appear on every page
  pages = list(
    phs_page("Overview"),                   # Uses globals only
    phs_page("Detail",
      controls = phs_control_panel(          # Adds its own filters
        phs_filter_select("subtype", ...),
        mode = "batch"                       # Staged changes, Apply button
      )
    )
  )
)
```

## Grouping pages with topics

Both templates support
[`phs_topic()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_topic.md)
to group related pages under navbar dropdowns.

``` r
pages = list(
  phs_topic("Vaccination uptake", icon = "shield-plus",
    phs_page("MMR", phs_section("Data", phs_kpi(title = "Uptake", value = "94.2%"))),
    phs_page("Flu", phs_section("Data", phs_kpi(title = "Uptake", value = "72.1%")))
  ),
  phs_page("Summary", phs_section("Overview", phs_text("Overview text.")))
)
```

## The generic entry point

[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
and
[`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md)
are convenience wrappers around
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md).

``` r
# These are equivalent:
phs_publication(title = "My pub", home_page = phs_home_page(...), pages = list(...))
phs_app(type = "publication", title = "My pub",
        home_page = phs_home_page(...), pages = list(...))

# These are equivalent:
phs_data_explorer(title = "My explorer", global_controls = list(...), pages = list(...))
phs_app(type = "data_explorer", title = "My explorer",
        global_controls = list(...), pages = list(...))
```

Use
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md)
directly when you want the generic entry point.

## Choosing the right template

| Scenario                      | Template      |
|-------------------------------|---------------|
| Quarterly statistical release | Publication   |
| Annual report with commentary | Publication   |
| Interactive dashboard         | Data explorer |
| Management information tool   | Data explorer |
| Public-facing data tool       | Data explorer |
| Simple data presentation      | Publication   |
