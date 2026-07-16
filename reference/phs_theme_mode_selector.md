# Theme mode selector UI

Creates a segmented button control for selecting the display mode.
Supports three modes: Light, Dark, and Auto (follow device preference).
Usually used via `page_phs_dashboard()` with `theme_mode = TRUE`, so no
server code is required for theme switching or logo updates.

This component is designed to be placed inside the 'More' dropdown menu
in PHS apps. It uses Bootstrap 5 button groups with radio inputs for an
accessible, keyboard-navigable toggle.

## Usage

``` r
phs_theme_mode_selector(id = "phs_theme_mode", name = id)
```

## Arguments

- id:

  Character string. Base ID for the selector. Used to derive the
  options-panel ID (`phs-theme-options-<id>`) referenced by
  `aria-controls` on the toggle button. Default: "phs_theme_mode".

- name:

  Character string. Kept for API compatibility, not used internally.
  Default: same as `id`.

## Value

A Shiny UI element containing the theme mode buttons.

## See also

Other theme:
[`phs_get_theme_mode()`](https://public-health-scotland.github.io/phsshiny/reference/phs_get_theme_mode.md),
[`phs_theme()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# The selector is automatically included in page_phs_dashboard()
# but can be used manually:
phs_theme_mode_selector("my_theme_mode")
} # }
```
