# Create a topic descriptor (subpage group)

Groups multiple pages under a single navbar dropdown menu. Use topics to
organise related pages without cluttering the main navigation bar.

## Usage

``` r
phs_topic(title, ..., icon = NULL, id = NULL)
```

## Arguments

- title:

  Character. Topic label shown in the navbar dropdown.

- ...:

  One or more
  [`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
  descriptors. These become the sub-items in the dropdown menu.

- icon:

  Character or `NULL`. A [Bootstrap
  Icon](https://icons.getbootstrap.com/) name shown next to the dropdown
  label. Optional.

- id:

  Character or `NULL`. Custom navigation ID. If `NULL`, one is generated
  from `title`.

## Value

An S3 object of class `c("phs_topic", "phs_content")`.

## See also

[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md),
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md)

Other pages:
[`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md),
[`phs_home_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_home_page.md),
[`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md),
[`phs_navigate()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate.md),
[`phs_navigate_back()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate_back.md),
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_topic("Vaccination Uptake",
  icon = "shield-plus",
  phs_page(
    "MMR",
    phs_section("Overview", phs_kpi(title = "Uptake", value = "94.2%"))
  ),
  phs_page(
    "Flu",
    phs_section("Overview", phs_kpi(title = "Uptake", value = "72.1%"))
  )
)
} # }
```
