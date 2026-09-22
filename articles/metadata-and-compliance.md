# Metadata and compliance

## Overview

Metadata in phsshiny is the information about your application and its
data that the framework uses to build headers, footers, and the
compliance pages. You supply it once, as plain named lists, and the
framework decides where it appears. The current implementation is
aligned to basic core requirements, but is likely to expand and change
over time to ensure a clear and consistent approach.

At the moment, there are three places metadata lives:

1.  App-level `metadata` - describes the publication as a whole.
2.  Component-level `metadata`- describes a single component, like a
    table or chart.
3.  Publication-state files (`meta/phs-app-history.yml` and
    `meta/phs-data-history.yml`). These track release and data-update
    history over time and are covered in
    [`vignette("publication-state")`](https://code.publichealthscotland.scot/phsshiny/articles/publication-state.md).

All the metadata content is optional while decisions are still being
made and implemented. The expectation is that this will gain structure
with formally agreed standards based on app type and content included.

## App-level metadata

Pass `metadata` to any app builder, and data to any of the optional
arguments.

``` r
phs_publication(
  title = "[Topic] incidence in Scotland",
  home_page = phs_home_page(...),
  metadata = list(
    description       = "Annual statistics on [topic] incidence in Scotland.",
    contact           = list(name = "[Topic] team",
                             email = "phs.topic@phs.scot"),
    publication_date  = "2026-01-01",
    publication_type  = "Annual report",
    publication_info  = "National statistics",
    period_covered    = "2025 calendar year",
    next_update       = "2027-01-01",
    data_sources      = c("Topic data", "Other data"),
    data_updated      = "2025-12-31",
    update_frequency  = "Annual",
    statistics_description = "Methodology and quality notes.",
    version           = "1.2.0"
  )
)
```

What each argument does:

| Key                                 | Where it appears                                                |
|-------------------------------------|-----------------------------------------------------------------|
| `description`                       | About app page                                                  |
| `contact` (list of `name`, `email`) | About app, contact pages, footer                                |
| `publication_date`                  | Homepage meta strip (when no data-history file is present)      |
| `publication_type`                  | Homepage header (fixed by the official-statistics subtypes)     |
| `publication_info`                  | Short free-text line above the title on the home page           |
| `period_covered`                    | Home-page meta strip (when no data-history file is present)     |
| `next_update`                       | Home-page meta strip                                            |
| `data_sources`                      | About data page                                                 |
| `data_updated`                      | About data page                                                 |
| `update_frequency`                  | About data page                                                 |
| `statistics_description`            | About statistics page                                           |
| `version`                           | Footer                                                          |
| `publication_subtype`               | Accreditation badge or pill (set automatically by the subtypes) |

The official-statistics subtype wrappers set `publication_type` and
`publication_subtype` for you and refuse a custom `publication_type`.
See
[`vignette("app-types")`](https://code.publichealthscotland.scot/phsshiny/articles/app-types.md).

When a publication-state file is present, its values take precedence
over the matching metadata keys for the home-page meta strip. The
metadata keys are the fallback for apps that do not track state files.

## Component-level metadata

[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
and
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
accept their own `metadata` list,
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
does not take a `metadata` argument just now. Metadata is rendered as a
small caption in the card footer, and it feeds the automatic about-data
page.

``` r
phs_table(
  topic_data,
  caption  = "Topic incidence by type",
  metadata = list(
    source          = "Topic data",
    data_period     = "2020 to 2025",
    update_frequency = "Annual",
    coverage        = "Scotland",
    notes           = "Provisional for the latest year."
  )
)
```

The keys `source`, `data_period`, `update_frequency`, `notes`, `model`,
and `coverage` get friendly labels. Any other key is title-cased
automatically, so you are free to add your own.

When the app has an about-data page enabled, every table with metadata
is surfaced there automatically, and an “About this data” link appears
opposite the caption in the card footer.

## Wiring data into components

Components display data in one of two ways:

- *Static data* passed as a `data.frame` directly, rendered as is, with
  filters applied if any are in scope.
- *Reactive data* passed a function that returns a `data.frame`. The
  framework calls it when inputs change.

``` r
# Static
phs_table(hospital_data, caption = "Activity")

# Reactive
phs_table(function() subset(hospital_data, Board == "NHS Lothian"))
```

[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)
and
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
both require data, and both take it as their first argument. Declaring
it is what lets filters, the data tab and the download all see the same
data. A visual with no data of its own belongs in
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md).
The
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
component is either static, taking a literal `value`, or data-driven,
taking `data`, `column`, and `calc`.

``` r
# Static KPI
phs_kpi(title = "Admissions", value = 12500)

# Data-driven KPI: aggregate a column
phs_kpi(title = "Admissions", data = hospital_data,
        column = "Admissions", calc = "sum")
```

`calc` is one of `"sum"`, `"mean"`, `"median"`, `"count"`, `"max"`, or
`"min"`. Filters in scope apply before the aggregation runs, so a
data-driven KPI updates as the user filters.

Inside a
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
server or a chart render function, read the current filtered data with
[`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md)
and guard empty results with
[`phs_require_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_require_data.md).

``` r
phs_chart(
  hospital_data,
  function(data) {
    phs_require_data(data)        # shows a friendly message if empty
    ggplot2::ggplot(data, ggplot2::aes(Year, Admissions)) +
      ggplot2::geom_line()
  },
  alt_text = "Line chart of admissions by year"
)
```

See
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md)
for how data and filters fit together.

## About and compliance pages

phsshiny generates a set of standard pages and lists them in the “More”
menu. Each page is gated by a config flag, and most also need the
relevant metadata before they render.

It is unlikely a direct configuration would be required, but can be done
like this:

``` r
phs_publication(
  title = "My publication",
  home_page = phs_home_page(...),
  config = list(
    compliance = list(
      cookies = list(enabled = FALSE),
      about_statistics = list(enabled = TRUE)
    )
  )
)
```

### About pages

These pages are unique to the application and designed around its
content. There are requirements, such as maintaining a log of data
updates and providing information about the contents, which this
approach attempts to collect and show as standardised output for users
to find and review.

A page is skipped when it is disabled in config, or when it is enabled
but has no content to show. For example, the about-app page does not
render if there is no description, no contact, and no release history.
This wouldn’t meet the governance requirements in most cases, but this
isn’t directly handled at the moment.

| Page             | Config flag                           | Main inputs                                                                             |
|------------------|---------------------------------------|-----------------------------------------------------------------------------------------|
| About app        | `compliance.about_app.enabled`        | `description`, `contact`, app-release history                                           |
| About data       | `compliance.about_data.enabled`       | `data_sources`, `data_updated`, `update_frequency`, table metadata, data-update history |
| About statistics | `compliance.about_statistics.enabled` | `statistics_description`                                                                |

### Compliance pages

The compliance pages are a collection of required pages relevant to
regulatory and default contents. Most of the content is repeated from
app to app, or could mostly be auto-generated.

| Page          | Config flag                                  | Main inputs                       |
|---------------|----------------------------------------------|-----------------------------------|
| Accessibility | `compliance.accessibility_statement.enabled` | App title, contact email          |
| Privacy       | `compliance.privacy_notice.enabled`          | App title                         |
| Cookies       | `compliance.cookies.enabled`                 | App title                         |
| Terms         | `compliance.terms_and_conditions.enabled`    | App title                         |
| Contact       | `compliance.contact.enabled`                 | App title, contact name and email |

The accessibility, privacy, cookies, terms, and contact pages render
from markdown templates in `inst/templates/`, with the app title and
contact details substituted in. You can disable any page, or replace the
template content, through config. See
[`vignette("customisation")`](https://code.publichealthscotland.scot/phsshiny/articles/customisation.md).

## What is still implicit

A few behaviours are not yet configurable and are worth knowing.

- Every table with metadata is surfaced on the about-data page. There is
  no per-table opt-out yet.
- The home-page meta strip prefers state-file values over metadata keys
  and ignores future-dated data-history entries.
- A handful of metadata keys are consumed only by specific chrome
  (`publication_info`, `version`), so they have no effect unless that
  chrome is shown.

This is an area with more work planned. A significant proportion of this
includes collaborating with subject matter experts across the
organisation, including identifying clear responsibilities for
maintenance, especially considering legal, regulatory, and general
governance requirements.
