# Extract standardised theme tokens from parsed SCSS data

Converts the output of
[`parse_scss_variables()`](https://public-health-scotland.github.io/phsshiny/reference/parse_scss_variables.md)
into a standardised token list consumed by
[`build_phs_theme()`](https://public-health-scotland.github.io/phsshiny/reference/build_phs_theme.md).

## Usage

``` r
extract_theme_tokens(parsed)
```

## Arguments

- parsed:

  List. Output from
  [`parse_scss_variables()`](https://public-health-scotland.github.io/phsshiny/reference/parse_scss_variables.md).

## Value

Named list with elements: `bg`, `fg`, `primary`, `secondary`, `success`,
`warning`, `danger`, `info`, `base_font_name`, `heading_font_name`.
