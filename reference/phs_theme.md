# Create a PHS-branded Bootstrap theme

Creates a Bootstrap theme using PHS design tokens. The theme ensures
consistent visual identity across PHS applications including
accessibility-compliant colour combinations. Design tokens are parsed
directly from SCSS, with YAML available as a fall-back.

## Usage

``` r
phs_theme(preset = "phs", brand = NULL, ...)
```

## Arguments

- preset:

  Character string. Theme preset to use. Options:

  - `"phs"`: Standard PHS theme (default) with automatic dark mode
    support

  - `"phs-dark"`: Force dark mode variant

- brand:

  Character string or NULL. Path to custom brand.yml file. If NULL, uses
  the default PHS brand file from the package.

- ...:

  Additional arguments passed to
  [`bs_theme()`](https://rstudio.github.io/bslib/reference/bs_theme.html).

## Value

A
[`bslib::bs_theme`](https://rstudio.github.io/bslib/reference/bs_theme.html)
object.

## Details

The theme parses design tokens directly from `inst/sass/phs-brand.scss`.
If SCSS parsing fails, it falls back to `inst/brand/_brand.yml`. All
colour combinations meet WCAG 2.1 AA+ contrast requirements.

## See also

[`bs_theme()`](https://rstudio.github.io/bslib/reference/bs_theme.html)

Other theme:
[`phs_get_theme_mode()`](https://public-health-scotland.github.io/phsshiny/reference/phs_get_theme_mode.md),
[`phs_theme_mode_selector()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme_mode_selector.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Use default PHS theme
theme <- phs_theme()

# Use with Shiny app
ui <- fluidPage(
  theme = phs_theme(),
  h1("My PHS Dashboard")
)
} # }
```
