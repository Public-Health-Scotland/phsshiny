# Read and cache the bundled OSR accredited official statistics badge

Reads the SVG file once on first call and memoises the result. Inlining
the SVG directly into the header markup avoids any dependency on a Shiny
resource path resolving correctly at runtime, lets the icon be styled
via CSS (currentColor, sizing) and keeps the page request count down by
one. The SVG ships with the package at `inst/www/img/osr-aos-logo.svg`.

## Usage

``` r
osr_aos_svg()
```
