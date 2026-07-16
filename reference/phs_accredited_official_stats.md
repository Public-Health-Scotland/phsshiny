# Accredited official statistics application

Build an accredited official statistics publication. The OSR mark is
rendered right-aligned in the home-page header.

## Usage

``` r
phs_accredited_official_stats(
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

## See also

Other app-builders:
[`phs_app()`](https://public-health-scotland.github.io/phsshiny/reference/phs_app.md),
[`phs_data_explorer()`](https://public-health-scotland.github.io/phsshiny/reference/phs_data_explorer.md),
[`phs_official_stats()`](https://public-health-scotland.github.io/phsshiny/reference/phs_official_stats.md),
[`phs_official_stats_in_dev()`](https://public-health-scotland.github.io/phsshiny/reference/phs_official_stats_in_dev.md),
[`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_accredited_official_stats(
  title = "Childhood Immunisation Statistics",
  home_page = phs_home_page(phs_section("Overview", phs_text("..."))),
  metadata = list(
    publication_date = "2026-03-24"
  )
)
} # }
```
