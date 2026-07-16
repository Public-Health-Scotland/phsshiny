# Core app builder

Internal pipeline that assembles a complete PHS app from content
descriptors. Both
[`build_publication_app()`](https://public-health-scotland.github.io/phsshiny/reference/build_publication_app.md)
and
[`build_data_explorer_app()`](https://public-health-scotland.github.io/phsshiny/reference/build_data_explorer_app.md)
delegate here.

The build flow is, in order:

1.  Assemble content pages (home + user pages)

2.  Read publication-state files

3.  Pre-check which system pages will exist

4.  Build base context and materialise content pages

5.  Build the combined "More" dropdown

6.  Build the navbar brand

7.  Build the banner

8.  Build the footer

9.  Assemble UI

10. Build server

11. Return the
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
  config = list(),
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

  List. Merged configuration.

- theme_mode:

  Logical. Include theme mode toggle.

- ...:

  Additional arguments (currently unused).

## Value

A [`shiny::shinyApp`](https://rdrr.io/pkg/shiny/man/shinyApp.html)
object.
