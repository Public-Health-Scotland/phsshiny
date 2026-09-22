# Create a general PHS application

The primary entry point for building PHS Shiny applications. Creates a
complete, standardised application from content descriptors. Application
developers provide content, the framework handles all Shiny UI, server
code, navigation, compliance pages, and styling.

## Usage

``` r
phs_app(
  type = "publication",
  title,
  subtitle = NULL,
  home_page = NULL,
  pages = list(),
  global_controls = NULL,
  metadata = list(),
  config = NULL,
  theme_mode = TRUE,
  banner = NULL,
  ...
)
```

## Arguments

- type:

  Character. Application type. Currently supported: `"publication"`
  (default), `"data_explorer"`.

- title:

  Character. Application title (shown in the navbar and browser tab).

- subtitle:

  Character or `NULL`. Subtitle shown after the title (e.g.,
  `"Annual publication"`).

- home_page:

  A
  [`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
  or
  [`phs_home_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_home_page.md)
  descriptor for the landing page. Required for publications; optional
  for data explorers.

- pages:

  List of
  [`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
  or
  [`phs_topic()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_topic.md)
  descriptors. The content pages of the application. About and
  compliance pages (accessibility, privacy, data, statistics) are added
  automatically.

- global_controls:

  A [`list()`](https://rdrr.io/r/base/list.html) of filter and switch
  descriptors
  ([`phs_filter_select`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md),
  [`phs_filter_range`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md),
  etc.), or `NULL`. Global filters apply to every component on every
  page that includes a
  [`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
  (unless the panel sets `global_controls = FALSE` or a component opts
  out with `filters = NULL`). Global filter values persist across page
  navigation. Default: `NULL`.

- metadata:

  Named list. Publication metadata used for about pages, compliance
  pages, and the footer. Expected keys:

  description

  :   Character. Description of the publication.

  contact

  :   List with `name` and/or `email`.

  publication_date

  :   Character. Publication date (e.g. "2024-06-15"). Shown in the
      home-page header when no `phs-data-history.yml` state file is
      present.

  publication_type

  :   Character. Type of publication (e.g. "Annual report", "Statistical
      release"). Shown in the header. Fixed automatically by the
      official-statistics subtypes, see
      [`phs_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats.md).

  publication_info

  :   Character. Short free-text line shown above the title on the
      home-page header.

  period_covered

  :   Character. Reporting period shown in the home-page meta strip when
      no data-history state file is present.

  next_update

  :   Character. Next update date.

  data_sources

  :   Character vector. Data source names.

  data_updated

  :   Character. When data was last updated.

  update_frequency

  :   Character. How often data is updated.

  statistics_description

  :   Character. Statistical methodology.

  version

  :   Character. Application version shown in the footer.

  publication_subtype

  :   Character. Machine-readable subtype key, set automatically by the
      official-statistics subtypes. Drives the accreditation badge or
      pill. Not normally set by hand.

  All keys are optional. Pages and footer elements that have no metadata
  to show are omitted rather than rendered empty.

- config:

  List, character, or `NULL`. Settings that override the package
  defaults, as a named list or the path to a YAML file that holds its
  settings under a `default` section. See
  [`vignette("configuration")`](https://code.publichealthscotland.scot/phsshiny/articles/configuration.md)
  for every setting and what it does.

- theme_mode:

  Logical. Enable the light/dark/auto theme toggle. Default: `TRUE`.

- banner:

  A
  [`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md)
  object or `NULL`. Optional application-wide banner displayed between
  navbar and header for notifying users about app status (test, beta,
  prerelease, etc.). Default: `NULL` (no banner).

- ...:

  Additional arguments reserved for future app types.

## Value

A Shiny app object
([`shiny::shinyApp`](https://rdrr.io/pkg/shiny/man/shinyApp.html)).

## See also

[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md),
[`phs_home_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_home_page.md),
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md),
[`phs_topic()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_topic.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md)

Other app-builders:
[`phs_accredited_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accredited_official_stats.md),
[`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md),
[`phs_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats.md),
[`phs_official_stats_in_dev()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats_in_dev.md),
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)

## Examples

``` r
if (FALSE) { # \dontrun{
app <- phs_app(
  type = "publication",
  title = "Cancer Incidence in Scotland",
  subtitle = "Annual publication",
  home_page = phs_home_page(
    phs_section(
      "Overview",
      phs_text("Cancer incidence summary for Scotland.")
    )
  ),
  pages = list(
    phs_page(
      "Trends",
      phs_section(
        "Key Findings",
        phs_kpi(title = "New cases", value = 35000, trend = "+2.1%"),
        phs_text("Incidence has risen slightly.")
      )
    )
  ),
  metadata = list(
    contact = list(name = "Cancer Team", email = "phs.cancer@phs.scot")
  )
)

shiny::runApp(app)
} # }
```
