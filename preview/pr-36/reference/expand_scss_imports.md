# Expand SCSS imports in a file

Recursively reads a SCSS file and expands any `@import` statements by
inlining the imported file content. This is necessary when combining
SCSS files into a single string for passing to
[`bslib::bs_add_rules()`](https://rstudio.github.io/bslib/reference/bs_bundle.html),
which loses the file path context needed for import resolution.

## Usage

``` r
expand_scss_imports(file_path)
```

## Arguments

- file_path:

  Character string. Absolute path to the SCSS file.

## Value

Character vector. Lines of SCSS with imports expanded.
