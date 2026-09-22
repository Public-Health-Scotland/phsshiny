# Busy-state dependency

Attaches the script that marks a card `aria-busy` while one of its
outputs recomputes, so assistive technology hears what the fade in the
stylesheet shows.
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
attaches it once per application.

## Usage

``` r
phs_busy_state_dependency()
```

## Value

An
[`htmltools::htmlDependency`](https://rstudio.github.io/htmltools/reference/htmlDependency.html).
