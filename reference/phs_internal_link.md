# Create a link to another page in the app

Builds a link that switches to another page of the application without a
full reload. The link carries the target page id, and the app's
navigation script handles the click.

The usual place for a link is inside prose, so pass the result to
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md)
as one of its pieces. It cannot be given directly to
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
or
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
which only accept content descriptors. Inside your own Shiny UI, for
example within
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
use it like any other tag.

## Usage

``` r
phs_internal_link(label, target_id, class = NULL)
```

## Arguments

- label:

  Character. The link text displayed to the user.

- target_id:

  Character. Id of the target page, for example `"accessibility"` or
  `"about-data"`. Pages nested under a topic join their ids with two
  underscores, for example `"vaccination_uptake__flu"`.

- class:

  Character or `NULL`. Additional CSS classes.

## Value

An `htmltools` anchor tag that also carries the class
`phs_internal_link`, which is how
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md)
tells it apart from other tags.

## See also

Other pages:
[`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md),
[`phs_home_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_home_page.md),
[`phs_navigate()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate.md),
[`phs_navigate_back()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate_back.md),
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md),
[`phs_topic()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_topic.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Inside a sentence in a text block
phs_text(
  "Read the ",
  phs_internal_link("accessibility statement", "accessibility"),
  " before publishing."
)

# Inside your own UI
phs_custom(ui = htmltools::tags$p(
  phs_internal_link("About this data", "about-data")
))
} # }
```
