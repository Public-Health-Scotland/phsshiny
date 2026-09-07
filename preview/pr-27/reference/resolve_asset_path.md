# Resolve asset file path

Resolves paths to asset files (images, logos, etc.) in the package.
Checks for absolute paths first, then looks in package `inst/www/img/`
and `inst/www/` directories. Used by theme-aware images (e.g. navbar and
footer logos) so the correct asset is served for the current theme.

## Usage

``` r
resolve_asset_path(asset = NULL, subdir = "img")
```

## Arguments

- asset:

  Character string or NULL. Asset filename or full path. If a filename,
  will look in `inst/www/img/` first (when `subdir = "img"`), then
  `inst/www/`.

- subdir:

  Character string. Subdirectory within `www/` to search. Default:
  `"img"`.

## Value

Character string. URL path with forward slashes (e.g.
`phsshiny/img/phs-logo.svg`), or NULL if not found. Returned paths are
suitable for `src` attributes and theme-aware image switching.

## Examples

``` r
if (FALSE) { # \dontrun{
# Look for logo in inst/www/img/
resolve_asset_path("phs-logo.svg")

# Look in a different subdirectory
resolve_asset_path("icon.png", subdir = "icons")

# Use absolute path
resolve_asset_path("/path/to/logo.png")
} # }
```
