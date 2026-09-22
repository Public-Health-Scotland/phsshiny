# Create a text block from a Markdown file

Defines a block of prose read from a Markdown file when the app is
built. Use it for longer content such as a methodology section that is
easier to maintain in its own file next to the app. For short inline
prose, and for links to other pages, use
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md).

A missing file renders a visible "File not found" note and raises a
warning, so one absent file does not stop the rest of the app.

## Usage

``` r
phs_text_file(path)
```

## Arguments

- path:

  Character. Path to a Markdown file, either absolute or relative to the
  app's working directory.

## Value

An object of class `c("phs_text_file", "phs_text", "phs_content")`.

## See also

[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md)

Other content:
[`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_text_file("methodology.md")
} # }
```
