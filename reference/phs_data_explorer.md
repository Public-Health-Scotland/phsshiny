# Create a PHS data explorer application

Convenience wrapper for `phs_app(type = "data_explorer", ...)`. Creates
a standardised data explorer application with tabbed navigation,
compliance pages, and consistent PHS branding.

The data explorer type is intentionally minimal at this stage. It
behaves like
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
but makes `home_page` optional and omits the publication-specific
home-page header chrome. Filters and control panels work identically
across all app types.

Data explorer apps typically include page-level filters via
[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
with
[`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md),
[`phs_filter_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md),
etc. Filters are defined per page and automatically bind to data
components (tables, charts, KPIs).

## Usage

``` r
phs_data_explorer(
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
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md),
[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md),
[`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md)

Other app-builders:
[`phs_accredited_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accredited_official_stats.md),
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md),
[`phs_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats.md),
[`phs_official_stats_in_dev()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats_in_dev.md),
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Sample data
hospital_data <- data.frame(
  Board = rep(c("NHS Lothian", "NHS GGC"), each = 4),
  Year = rep(2021:2024, 2),
  Admissions = c(1200, 1300, 1250, 1400, 2100, 2200, 2150, 2300)
)

app <- phs_data_explorer(
  title = "Hospital Activity Explorer",
  pages = list(
    phs_page("Summary",
      controls = phs_control_panel(
        phs_filter_select("board",
          column = "Board",
          label = "NHS Board",
          choices = c("NHS Lothian", "NHS GGC")
        ),
        phs_filter_range("year",
          column = "Year",
          label = "Year", min = 2021, max = 2024
        )
      ),
      phs_section("Key Metrics",
        layout = "columns",
        phs_kpi(
          title = "Admissions", data = hospital_data,
          column = "Admissions", calc = "sum"
        ),
        phs_kpi(
          title = "National Total", data = hospital_data,
          column = "Admissions", calc = "sum", filters = NULL
        )
      ),
      phs_section(
        "Activity Data",
        phs_table(hospital_data, caption = "Hospital Activity")
      )
    )
  ),
  metadata = list(
    contact = list(email = "phs.hospital@phs.scot")
  )
)

shiny::runApp(app)
} # }
```
