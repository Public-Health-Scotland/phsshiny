# Build YAML structure from parsed SCSS

Build YAML structure from parsed SCSS

## Usage

``` r
build_yaml_structure(parsed, meta = NULL, version = "unknown")
```

## Arguments

- parsed:

  List. Parsed SCSS variables.

- meta:

  List. Metadata to include.

- version:

  Character. Package version to stamp into the default metadata. Ignored
  when `meta` is supplied.

## Value

List. YAML structure.
