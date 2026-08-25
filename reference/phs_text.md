# Create a text / Markdown content descriptor

Defines a block of Markdown text. Accepts either inline Markdown or a
file path to a `.md` file. The text is rendered to HTML at
materialisation time.

## Usage

``` r
phs_text(content)
```

## Arguments

- content:

  Character. Either inline Markdown text or a file path ending in `.md`,
  `.markdown`, or `.Rmd`.

## Value

An object of class `c("phs_text", "phs_content")`.

## See also

[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md)

Other content:
[`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Inline Markdown
phs_text("This publication presents **key findings** on cancer incidence.")

# From a file
phs_text("methodology.md")
} # }
```
