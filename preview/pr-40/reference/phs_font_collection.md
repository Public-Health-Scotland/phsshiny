# The family and its fallbacks, as a font collection

A
[`bslib::font_collection()`](https://rstudio.github.io/sass/reference/font_face.html)
naming the packaged family first and its fallbacks after it. The family
is wrapped in a
[`bslib::font_link()`](https://rstudio.github.io/sass/reference/font_face.html)
pointing at the stylesheet the package serves, so the collection carries
the faces with it. A theme built from it delivers the typeface wherever
it is used, including a bare `shiny::fluidPage(theme = phs_theme())`
that never goes through
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md).

## Usage

``` r
phs_font_collection(name)
```

## Arguments

- name:

  Character. The packaged family, such as `"Source Sans 3"`.

## Value

A
[`bslib::font_collection`](https://rstudio.github.io/sass/reference/font_face.html)
object.
