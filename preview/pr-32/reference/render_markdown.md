# Render markdown to sanitised HTML

The single path from markdown text to page HTML. Renders with the
markdown package, then removes anything that could run as script through
[`sanitise_html_fragment()`](https://code.publichealthscotland.scot/phsshiny/reference/sanitise_html_fragment.md).

## Usage

``` r
render_markdown(text)
```

## Arguments

- text:

  Character scalar of markdown.

## Value

An
[`htmltools::HTML()`](https://rstudio.github.io/htmltools/reference/HTML.html)
string.
