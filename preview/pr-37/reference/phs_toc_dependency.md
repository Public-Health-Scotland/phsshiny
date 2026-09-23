# htmlDependency for the TOC IntersectionObserver script

Registers `phs-toc.js` once per app. The script attaches an
IntersectionObserver per `.phs-toc` sidebar present on the page,
updating `aria-current="location"` on the active link as the user
scrolls. The script is loaded once at the app level rather than per TOC
instance so the observer logic can dedupe across multiple pages with
TOCs.

## Usage

``` r
phs_toc_dependency()
```

## Value

An
[`htmltools::htmlDependency`](https://rstudio.github.io/htmltools/reference/htmlDependency.html).
