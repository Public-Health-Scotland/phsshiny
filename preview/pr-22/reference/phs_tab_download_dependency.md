# htmlDependency for Tab-Download Toggle JS

Provides the JavaScript that toggles download buttons when switching
between Chart/Data tabs. Uses event delegation on
`[data-phs-tab-download]` containers, so the script is loaded once
regardless of how many tabbed charts exist in the app.

## Usage

``` r
phs_tab_download_dependency()
```

## Value

An
[`htmltools::htmlDependency`](https://rstudio.github.io/htmltools/reference/htmlDependency.html)
for the tab-download script.
