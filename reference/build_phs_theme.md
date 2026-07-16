# Build a PHS theme from standardised tokens

Shared theme constructor used by both the SCSS and YAML code paths in
[`phs_theme()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme.md).
Accepts the token list produced by
[`extract_theme_tokens()`](https://public-health-scotland.github.io/phsshiny/reference/extract_theme_tokens.md)
or
[`extract_theme_tokens_from_yaml()`](https://public-health-scotland.github.io/phsshiny/reference/extract_theme_tokens_from_yaml.md),
creates a
[`bslib::bs_theme()`](https://rstudio.github.io/bslib/reference/bs_theme.html),
attaches SCSS rules, and optionally forces dark mode.

## Usage

``` r
build_phs_theme(tokens, preset = "phs", ...)
```

## Arguments

- tokens:

  Named list. Theme colour/font tokens.

- preset:

  Character. `"phs"` or `"phs-dark"`.

- ...:

  Additional arguments forwarded to
  [`bslib::bs_theme()`](https://rstudio.github.io/bslib/reference/bs_theme.html).

## Value

A
[`bslib::bs_theme`](https://rstudio.github.io/bslib/reference/bs_theme.html)
object.
