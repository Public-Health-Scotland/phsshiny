# Build a Publication App

Internal builder that assembles a complete publication app from content
descriptors. Delegates to
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md).

This function exists as an extension point for publication-specific
logic (e.g., pre-processing metadata, adding publication-only defaults).
Currently a thin pass-through to
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md).

## Usage

``` r
build_publication_app(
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

  Character. Application title.

- subtitle:

  Character or `NULL`.

- home_page:

  A `phs_page` descriptor for the landing page, or `NULL`.

- pages:

  List of `phs_page` or `phs_topic` descriptors.

- metadata:

  Named list. Application metadata.

- config:

  List. Merged configuration, as returned by
  [`phs_config()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config.md).
  `NULL` uses the configuration currently in force, which is the
  defaults when the app has not loaded its own.

- theme_mode:

  Logical. Include theme mode toggle.

- ...:

  Additional arguments (currently unused).

## Value

A [`shiny::shinyApp`](https://rdrr.io/pkg/shiny/man/shinyApp.html)
object.
