# Build a PHS-scoped bslib card

Thin wrapper around
[`bslib::card()`](https://rstudio.github.io/bslib/reference/card.html)
that appends a `phs-card` class (and optionally a variant modifier) to
the resulting element. Use this in preference to a direct
`bslib::card(...)` call so PHS-specific SCSS overrides have a stable,
narrower hook than the bare `.card` bslib selector.

## Usage

``` r
phs_card_internal(..., variant = NULL)
```

## Arguments

- ...:

  Arguments forwarded to
  [`bslib::card()`](https://rstudio.github.io/bslib/reference/card.html).

- variant:

  Optional character. Variant modifier appended as `phs-card--<variant>`
  (e.g. `"chart"`, `"table"`).

## Value

The bslib card element with the PHS scope class added.
