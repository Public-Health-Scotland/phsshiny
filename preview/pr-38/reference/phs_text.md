# Create a text / Markdown content descriptor

Defines a block of prose. Give it one or more pieces. A piece is either
a string of Markdown or, for a link to another page in the app, the
result of
[`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md).
Pieces are joined exactly as given, so include the spaces you want
around a link. The Markdown is rendered to HTML when the app is built.

Every string is treated as prose, never as a file name. To read a block
from a Markdown file use
[`phs_text_file()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text_file.md).

Links to other websites need nothing special. Write them as ordinary
Markdown links, for example
`[PHS](https://www.publichealthscotland.scot)`.

## Usage

``` r
phs_text(...)
```

## Arguments

- ...:

  One or more pieces of text. Each piece is a character string of
  Markdown or a
  [`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md)
  result.

## Value

An object of class `c("phs_text", "phs_content")`.

## See also

[`phs_text_file()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text_file.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md)

Other content:
[`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_text_file()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text_file.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Inline Markdown
phs_text("This publication presents **key findings** on cancer incidence.")

# A link to another page in the app, inside a sentence
phs_text(
  "Definitions are on the ",
  phs_internal_link("about the data", "about-data"),
  " page."
)
} # }
```
