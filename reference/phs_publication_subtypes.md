# Publication subtypes

Defined wrappers around
[`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md)
for the specific UK statistical-publication classifications. Each
wrapper fixes `metadata$publication_type` to the right label and writes
a machine-readable `metadata$publication_subtype` key that rendering
uses to dispatch on (badge image vs. pill, default development banner,
etc).

- [`phs_accredited_official_stats()`](https://public-health-scotland.github.io/phsshiny/reference/phs_accredited_official_stats.md) -
  for publications accredited as official statistics by the Office for
  Statistics Regulation (OSR). Renders the "accredited official
  statistics" badge (image) in the home-page header.

- [`phs_official_stats()`](https://public-health-scotland.github.io/phsshiny/reference/phs_official_stats.md) -
  for official statistics that are not (yet) accredited. Renders a
  standardised purple pill labelled "Official statistics".

- [`phs_official_stats_in_dev()`](https://public-health-scotland.github.io/phsshiny/reference/phs_official_stats_in_dev.md) -
  for official statistics in development. Renders a standardised pill
  plus a development banner linking to the about-app page.

For any other reporting type, including management information, or
ad-hoc releases - use
[`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md)
directly and supply your own `metadata$publication_type` string.

## Arguments

- title:

  Character. Application title.

- subtitle:

  Character or `NULL`. App-level subtitle, shown on the home page
  header. Also used as the default for `metadata$description` if not
  otherwise supplied.

- home_page:

  A
  [`phs_home_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_home_page.md)
  descriptor. Required.

- pages:

  List of
  [`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md)
  or
  [`phs_topic()`](https://public-health-scotland.github.io/phsshiny/reference/phs_topic.md)
  descriptors.

- global_controls:

  A [`list()`](https://rdrr.io/r/base/list.html) of filter / switch
  descriptors, or `NULL`. See
  [`phs_app()`](https://public-health-scotland.github.io/phsshiny/reference/phs_app.md).

- metadata:

  Named list. The `publication_type` key is set by the wrapper and
  cannot be overridden, supplying it here errors. All other keys
  (description, contact, etc.) flow through unchanged.

- config:

  List, character, or `NULL`. See
  [`phs_app()`](https://public-health-scotland.github.io/phsshiny/reference/phs_app.md).

- theme_mode:

  Logical. Enable the light/dark/auto theme toggle.

- banner:

  A
  [`phs_banner()`](https://public-health-scotland.github.io/phsshiny/reference/phs_banner.md)
  object or `NULL`. For
  [`phs_official_stats_in_dev()`](https://public-health-scotland.github.io/phsshiny/reference/phs_official_stats_in_dev.md),
  defaults to a `phs_banner(type = "development")` that the consumer can
  override by supplying their own banner.

- ...:

  Additional arguments forwarded to
  [`phs_app()`](https://public-health-scotland.github.io/phsshiny/reference/phs_app.md).

## Value

A Shiny app object
([`shiny::shinyApp`](https://rdrr.io/pkg/shiny/man/shinyApp.html)).

## See also

[`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md),
[`phs_app()`](https://public-health-scotland.github.io/phsshiny/reference/phs_app.md)
