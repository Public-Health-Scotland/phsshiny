# Internal PHS Navbar

Creates the standard PHS navbar brand element for use with
[`bslib::page_navbar()`](https://rstudio.github.io/bslib/reference/page_navbar.html).
Shows only the PHS logo (with dark mode variant). Application title and
subtitle are displayed in the publication header below the navbar.

This is an internal component used by app template builders, not called
by app producers directly.

## Usage

``` r
phs_navbar_internal(
  theme_mode = TRUE,
  logo_light = "phs-logo.svg",
  logo_dark = "phs-logo-white.svg"
)
```

## Arguments

- theme_mode:

  Logical. Whether the app includes theme mode switching. Default:
  `TRUE`.

- logo_light:

  Character. Light mode logo filename (in `inst/www/img/`). Default:
  `"phs-logo.svg"`.

- logo_dark:

  Character or `NULL`. Dark mode logo filename. Default:
  `"phs-logo-white.svg"`.

## Value

An `htmltools::tags$div` element suitable for passing as the `title`
argument of
[`bslib::page_navbar()`](https://rstudio.github.io/bslib/reference/page_navbar.html).
