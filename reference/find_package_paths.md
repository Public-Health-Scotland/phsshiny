# Find package file paths

Locates the SCSS and YAML file paths, working both during package
development and when the package is installed.

## Usage

``` r
find_package_paths()
```

## Value

List with `scss`, `yaml` and `description` paths. Any of them is NULL
when it cannot be found.
