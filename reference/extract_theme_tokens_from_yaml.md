# Extract standardised theme tokens from YAML brand data

Converts YAML brand data (e.g., from `_brand.yml`) into the same
standardised token list produced by
[`extract_theme_tokens()`](https://public-health-scotland.github.io/phsshiny/reference/extract_theme_tokens.md).

## Usage

``` r
extract_theme_tokens_from_yaml(brand_tokens)
```

## Arguments

- brand_tokens:

  List. Output from
  [`yaml::read_yaml()`](https://yaml.r-lib.org/reference/read_yaml.html).

## Value

Named list with the same structure as
[`extract_theme_tokens()`](https://public-health-scotland.github.io/phsshiny/reference/extract_theme_tokens.md).
