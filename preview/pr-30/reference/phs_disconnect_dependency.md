# Disconnect dependency

Attaches the script that takes over when the connection to the server
drops. It shows the banner
[`phs_disconnect_ui()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disconnect_ui.md)
provides in place of Shiny's grey overlay, and freezes the controls that
need the server, so a reader keeps a readable page and is told what no
longer works.
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
attaches it once per application.

## Usage

``` r
phs_disconnect_dependency()
```

## Value

An
[`htmltools::htmlDependency`](https://rstudio.github.io/htmltools/reference/htmlDependency.html).
