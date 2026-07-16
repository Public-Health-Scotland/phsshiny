# Create an internal navigation link

Generates an anchor tag that navigates to another page or tab within the
application. The link uses JavaScript-based tab switching via
`Shiny.setInputValue()`, targeting the `"phs-nav"` navbar.

## Usage

``` r
phs_internal_link(label, target_id, class = NULL)
```

## Arguments

- label:

  Character. The link text displayed to the user.

- target_id:

  Character. Navigation ID of the target page. Use the page's nav ID
  (e.g., `"accessibility"`, `"vaccine-uptake/flu"`, `"about-data"`).

- class:

  Character or `NULL`. Additional CSS classes.

## Value

An `htmltools` tag (anchor element).

## See also

Other pages:
[`phs_dashboard()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dashboard.md),
[`phs_home_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_home_page.md),
[`phs_navigate()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate.md),
[`phs_navigate_back()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate_back.md),
[`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md),
[`phs_topic()`](https://public-health-scotland.github.io/phsshiny/reference/phs_topic.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Link to the accessibility page
phs_internal_link("View accessibility statement", "accessibility")

# Link to a subpage
phs_internal_link("See flu data", "vaccination-uptake/flu")

# Link to the "About the data" page
phs_internal_link("About this data", "about-data")
} # }
```
