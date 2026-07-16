# Theme-aware image for light/dark mode

Returns an `<img>` tag that switches its `src` based on the resolved
theme (`data-phs-resolved-theme` on the document). Both image paths are
provided explicitly; the PHS theme mode script reads the resolved theme
and sets `src` accordingly. No path derivation in JS.

## Usage

``` r
phs_theme_aware_img(
  asset_light,
  asset_dark = NULL,
  alt,
  class = "",
  subdir = "img",
  ...
)
```

## Arguments

- asset_light:

  Character. Light-mode asset filename (e.g. `"phs-logo.svg"`) or full
  path. Resolved via
  [`resolve_asset_path()`](https://public-health-scotland.github.io/phsshiny/reference/resolve_asset_path.md).
  Required.

- asset_dark:

  Character or NULL. Dark-mode asset filename (e.g.
  `"phs-logo-white.svg"`) or full path. If NULL, `asset_light` is used
  for all themes. Optional.

- alt:

  Character. Alt text for the image. Required (accessibility).

- class:

  Character. CSS class(es) for the image.

- subdir:

  Character. Subdirectory within `www/`. Default to `"img"`.

- ...:

  Other attributes passed to `htmltools::tags$img()` (e.g. `height`,
  `width`).

## Value

An `htmltools::tags$img` with `data-phs-asset-light` and optionally
`data-phs-asset-dark`. The theme mode script reads
`data-phs-resolved-theme` and sets `src`. Returns `NULL` if
`asset_light` is not found.

## Details

When `asset_dark` is provided, light mode uses `asset_light` and dark
mode uses `asset_dark`. When `asset_dark` is `NULL`, `asset_light` is
used for all theme modes (single image).

## See also

[`resolve_asset_path()`](https://public-health-scotland.github.io/phsshiny/reference/resolve_asset_path.md)
for resolving asset paths.

## Examples

``` r
if (FALSE) { # \dontrun{
# Navbar logo: light and dark paths (from www/img)
phs_theme_aware_img(
  "phs-logo.svg",
  "phs-logo-white.svg",
  alt = "PHS",
  class = "navbar-logo",
  height = "40"
)

# Footer OGL logo: light and dark paths
phs_theme_aware_img(
  "ogl-logo.svg",
  "ogl-logo-white.svg",
  alt = "Open Government Licence",
  class = "phs-footer-ogl-logo",
  height = "20"
)

# Single image for all themes (omit asset_dark)
phs_theme_aware_img("brand-icon.png", alt = "Brand", class = "icon")
} # }
```
