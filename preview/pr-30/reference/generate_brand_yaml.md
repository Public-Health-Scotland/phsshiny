# Generate brand YAML from SCSS source file

Parses SCSS variables from `inst/css/phs-brand.scss` and generates a
`_brand.yml` file. This makes SCSS the single source of truth while
maintaining YAML for cross-language compatibility and documentation.

## Usage

``` r
generate_brand_yaml(scss_path = NULL, output_path = NULL, meta = NULL)
```

## Arguments

- scss_path:

  Character string. Path to SCSS file. If NULL, uses the default package
  SCSS file.

- output_path:

  Character string. Path where YAML file should be written. If NULL,
  writes to the default location (`inst/brand/_brand.yml` during
  development, or returns YAML as string if package is installed). Use
  `output_path = FALSE` to return the YAML as a string.

- meta:

  List. Metadata to include in YAML (name, version, links, etc.). If
  NULL, uses default PHS metadata.

## Value

If `output_path = FALSE`, returns YAML as a character string. Otherwise,
writes to file and returns the string invisibly.

## Details

This function extracts:

- Colour palette (all `$phs-*` and `$grey-*` variables)

- Semantic colour mappings (primary, secondary, success, etc.)

- Spacing scale and base unit

- Typography settings (fonts, sizes, line heights)

- Layout constraints (max-width, breakpoints)

Variable references are resolved (e.g., `$primary: $phs-purple` becomes
`primary: phs-purple` in YAML).

The function automatically detects whether it's running during package
development (using the `inst/` directory) or from an installed package.

## Examples

``` r
if (FALSE) { # \dontrun{
# Generate YAML from SCSS (writes to default location)
generate_brand_yaml()

# Generate to specific location
generate_brand_yaml(output_path = "custom-brand.yml")

# Get YAML as string without writing to file
yaml_content <- generate_brand_yaml(output_path = FALSE)
} # }
```
