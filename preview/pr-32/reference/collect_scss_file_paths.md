# Collect ordered SCSS file paths from the package

Returns the paths to the three SCSS files in the order they must be
included: tokens, theme modes, then base styles. Only files that exist
on disk are returned.

## Usage

``` r
collect_scss_file_paths()
```

## Value

Character vector of absolute file paths.
