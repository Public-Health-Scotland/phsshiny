# The navbar's Filters control

Opens the filter sidebar, or the drawer on a narrow screen.
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
places it as the last child of the navbar's `.container-fluid`, after
`.navbar-collapse` rather than inside it, because the collapse is hidden
until a narrow-screen reader opens the menu. The script shows it only
while the open page has filters, and points it at that page's sidebar.

The label says what the control will do rather than what it opens, so a
reader who sees the word and a reader who hears `aria-expanded` are told
the same thing. It starts closed, so it starts on "Show filters", and
phs-filter-sidebar.js changes both together from then on.

## Usage

``` r
build_navbar_filters_control()
```

## Value

A `<button>` tag.
