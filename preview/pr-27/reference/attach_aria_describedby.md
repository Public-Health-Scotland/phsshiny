# Attach `aria-describedby` to an input tag

Walks the top-level tag and applies `aria-describedby`. If the tag is a
wrapper (e.g. Shiny's
[`shiny::dateInput()`](https://rdrr.io/pkg/shiny/man/dateInput.html)
returns `<div class="shiny-date-input">...`) the attribute is applied to
the inner control element. Otherwise it's applied to the tag itself.

This is conservative on purpose - we never blindly mutate every
descendant. If an input cannot be described via the top-level attribute,
the wrapper still links label/help/error via ids, which is sufficient
for assistive tech in practice.

## Usage

``` r
attach_aria_describedby(tag, described_by)
```

## Arguments

- tag:

  An htmltools tag.

- described_by:

  Character. Space-separated list of ids.

## Value

The tag with `aria-describedby` set.
