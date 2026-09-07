# Tutorial - build a publication

The [get
started](https://code.publichealthscotland.scot/phsshiny/articles/phsshiny.md)
article shows the destination in five minutes. This tutorial walks
through the same destination one decision at a time, so you can see
which descriptor solves which problem. By the end you will have a
publication application with multiple pages, filters, and a data refresh
wired in.

## 1 - pick the right template

Two templates cover the common cases:

- [`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
  for statistical releases. With a home page as the default entry, and
  long form content across pages with methodology and notes.
- [`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md)
  for interactive tools, where the home page is optional.

Interactivity and features work the same across both, so the choice is
mostly about whether you need a publication format with home page. If
the release is regulated, pick the subtype wrapper that matches, so the
accreditation mark and the publication type are included:

``` r
# Accredited official statistics - renders the OSR badge
phs_accredited_official_stats(title = "[Topic] incidence in Scotland",
                              home_page = phs_home_page(...),
                              pages     = list(...))

# Official statistics - renders a purple "Official statistics" tag
phs_official_stats(title = "[Topic] quarterly",
                   home_page = phs_home_page(...),
                   pages     = list(...))

# Official statistics in development - renders the tag plus a
# development banner linking to the about-app page.
phs_official_stats_in_dev(title = "New [topic] register",
                          home_page = phs_home_page(...),
                          pages     = list(...))
```

Each wrapper is a thin alias for
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
that fixes the publication type. They exist so the choice is visible at
the call site, not buried in an argument.

## 2 - sketch the page list

A publication is a navbar of pages. The home page is required, and
everything else is a
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
(or a group of pages with
[`phs_topic()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_topic.md)).

``` r
pages = list(
  # A grouped dropdown of related pages
  phs_topic("Topic",
    phs_page("Group A", phs_section(...)),
    phs_page("Group B", phs_section(...))
  ),
  phs_page("Data",
    phs_section("Tables",
      phs_table(my_data, caption = "Activity by area")
    )
  ),
  phs_page("Methodology",
    phs_section("Definitions",
      phs_text("Activity is counted on discharge date.")
    )
  )
)
```

See
[`vignette("navigation-and-routing")`](https://code.publichealthscotland.scot/phsshiny/articles/navigation-and-routing.md)
for topics, dashboards, and the table of contents.

## 3 - add filters

If users need to slice the data, lift the controls to `global_controls`
on the entry point. They render once and persist across pages:

``` r
phs_publication(
  title = "Hospital activity",
  global_controls = list(
    phs_filter_select("board", "Board", "NHS Board",
                      choices = unique(activity_data$Board),
                      multiple = TRUE),
    phs_filter_range_date("dates", "Date", "Date range",
                          start = "2020-01-01", end = "2024-12-31")
  ),
  home_page = phs_home_page(...),
  pages     = list(...)
)
```

Tables, charts, and KPIs apply every visible filter by default, with no
server code. Pass `controls = FALSE` on a page to suppress the panel
there, and `filters = NULL` on a component to opt it out individually.
See
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md).

## 4 - wire data history

If your release has a recurring data refresh, drop a
`meta/phs-data-history.yml` file next to `app.R`. The framework reads it
at build time and surfaces the most recent entry in the home-page meta
strip and on the about data page:

``` yaml
schema_version: 1
updates:
  - date: 2026-01-01
    period_covered: "2025"
    next_update: 2027-01-01
    sources: [...]
```

See
[`vignette("publication-state")`](https://code.publichealthscotland.scot/phsshiny/articles/publication-state.md)
for the full schema and
[`vignette("metadata-and-compliance")`](https://code.publichealthscotland.scot/phsshiny/articles/metadata-and-compliance.md)
for how it feeds the pages.

## 5 - run, deploy, iterate

``` r
shiny::runApp("app.R")          # local
rsconnect::deployApp(".")       # deploy
```

Iterate on the descriptors, and the framework handles the wiring.

## A data explorer in the same shape

A minimal explorer is identical in shape, with filters lifted to the
entry point and a dashboard page in place of the publication home page:

``` r
library(phsshiny)

phs_data_explorer(
  title = "Activity explorer",
  global_controls = list(
    phs_filter_select("board", "Board", "NHS Board",
                      choices = unique(activity_data$Board),
                      multiple = TRUE)
  ),
  pages = list(
    phs_dashboard("Overview",
      phs_section("Headline KPIs", layout = "columns", columns = 3,
        phs_kpi(title = "Admissions", data = activity_data,
                column = "Admissions", calc = "sum"),
        phs_kpi(title = "Bed days",   data = activity_data,
                column = "BedDays",    calc = "sum"),
        phs_kpi(title = "Average stay (days)", data = activity_data,
                column = "LOS",        calc = "mean")
      ),
      phs_section("Trend", width = "two-thirds",
        phs_chart(activity_data, plot_trend, alt_text = "Trend in activity over time")
      ),
      phs_section("By board", width = "third",
        phs_chart(activity_data, plot_by_board, alt_text = "Activity by NHS board")
      )
    )
  )
)
```

From here, the [Get
started](https://code.publichealthscotland.scot/phsshiny/articles/phsshiny.md)
“where to go next” table points to the reference articles for each area.
