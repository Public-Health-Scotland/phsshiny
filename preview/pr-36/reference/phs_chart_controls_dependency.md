# htmlDependency for Chart Controls Disclosure JS

Provides the toggle handler for the chart card's collapsible Controls
disclosure. Implements the W3C ARIA "disclosure" pattern: a
`<button aria-expanded aria-controls>` trigger paired with a sibling
`<div role="region" hidden>` panel. Uses event delegation on `document`
so the script is loaded once for the whole app even when many charts
have collapsible controls.

## Usage

``` r
phs_chart_controls_dependency()
```

## Value

An
[`htmltools::htmlDependency`](https://rstudio.github.io/htmltools/reference/htmlDependency.html)
for the chart-controls script.
