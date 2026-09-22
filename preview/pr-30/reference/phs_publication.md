# Create a PHS application for a publication

Convenience wrapper for `phs_app(type = "publication", ...)`. Creates a
standardised statistical publication with tabbed navigation, about and
compliance pages, and consistent PHS branding. A `home_page` is
required. Filters and control panels are available exactly as they are
for every other app type.

## Usage

``` r
phs_publication(
  title,
  subtitle = NULL,
  home_page,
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

[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md),
[`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md),
[`phs_home_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_home_page.md)

Other app-builders:
[`phs_accredited_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accredited_official_stats.md),
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md),
[`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md),
[`phs_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats.md),
[`phs_official_stats_in_dev()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats_in_dev.md)

## Examples

``` r
if (FALSE) { # \dontrun{
app <- phs_publication(
  title = "Hospital Activity Statistics",
  home_page = phs_home_page(
    phs_section(
      "Summary",
      phs_kpi(title = "Admissions", value = 250000),
      phs_text("Hospital activity has remained stable.")
    )
  ),
  pages = list(
    phs_page(
      "Data",
      phs_section(
        "Full Data",
        phs_table(my_data, caption = "Table 1: Hospital Activity")
      )
    )
  ),
  metadata = list(
    contact = list(email = "phs.hospital@phs.scot"),
    publication_date = "2024-06-01"
  )
)

shiny::runApp(app)
} # }
```
