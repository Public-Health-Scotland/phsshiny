# Core app builder

Internal pipeline that assembles a complete PHS app from content
descriptors. Both
[`build_publication_app()`](https://code.publichealthscotland.scot/phsshiny/reference/build_publication_app.md)
and
[`build_data_explorer_app()`](https://code.publichealthscotland.scot/phsshiny/reference/build_data_explorer_app.md)
delegate here.

The build flow is, in order:

1.  Assemble content pages (home + user pages)

2.  Read publication-state files

3.  Pre-check which system pages will exist

4.  Collect the declared datasets into the registry

5.  Build base context and materialise content pages

6.  Build the combined "More" dropdown

7.  Build the navbar brand

8.  Build the banner

9.  Build the footer

10. Assemble UI

11. Build server

12. Return the
    [`shiny::shinyApp`](https://rdrr.io/pkg/shiny/man/shinyApp.html)
    object

## Usage

``` r
build_app_core(
  title,
  subtitle = NULL,
  home_page = NULL,
  pages = list(),
  global_controls = NULL,
  metadata = list(),
  config = NULL,
  theme_mode = TRUE,
  banner = NULL,
  app_type = NULL,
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
