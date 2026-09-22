# Invalidate theme cache

Clears all cached theme objects and parsed SCSS. Call this during
development when SCSS tokens have changed and the theme needs to be
rebuilt from scratch.

## Usage

``` r
phs_invalidate_theme_cache()
```

## Value

Invisible `NULL`.
