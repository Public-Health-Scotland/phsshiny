# Create a home page descriptor

Convenience constructor for the application's landing page. Equivalent
to `phs_page("Home", ..., id = "home", icon = "house")` but ensures a
consistent ID and icon across all PHS applications.

Publications
([`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md))
require a home page. Data explorers
([`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md))
treat it as optional.

## Usage

``` r
phs_home_page(..., title = "Home", icon = "house", controls = FALSE)
```

## Arguments

- ...:

  Content descriptors (`phs_section`, `phs_kpi`, `phs_text`, etc.) to
  include on the home page.

- title:

  Character. Title for the home page tab label. Default: `"Home"`.

- icon:

  Character. Bootstrap icon name. Default: `"house"`.

- controls:

  Either a
  [`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
  descriptor, `NULL`, or `FALSE`. The home page defaults to `FALSE` (no
  control panel) - landing pages typically present static narrative plus
  headline KPIs that don't take filters. Pass an explicit
  `phs_control_panel(...)` when the home page hosts data components that
  should respond to filters, or `NULL` to opt into the implicit-panel
  smart default that other pages use.

## Value

A `phs_page` descriptor with `id = "home"`.

## See also

[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md),
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)

Other pages:
[`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md),
[`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md),
[`phs_navigate()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate.md),
[`phs_navigate_back()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate_back.md),
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md),
[`phs_topic()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_topic.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_home_page(
  phs_section(
    "About this publication",
    phs_text("Quarterly report on child health indicators.")
  ),
  phs_section("Key Statistics",
    layout = "columns",
    phs_kpi(title = "MMR Uptake", value = "94.2%"),
    phs_kpi(title = "Flu Uptake", value = "72.1%")
  )
)
} # }
```
