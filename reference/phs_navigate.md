# Programmatic navigation

Navigates to a page from within a Shiny server function. Sends a custom
message to the router JS, which updates the URL to the page's route and
switches to it.

## Usage

``` r
phs_navigate(path, query = NULL, session = shiny::getDefaultReactiveDomain())
```

## Arguments

- path:

  Character. The `page_id` to navigate to (the same id used by
  [`phs_internal_link()`](https://public-health-scotland.github.io/phsshiny/reference/phs_internal_link.md)
  and `phs_page(id = )`).

- query:

  Named list. Optional query parameters to append.

- session:

  Shiny session.

## See also

Other pages:
[`phs_dashboard()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dashboard.md),
[`phs_home_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_home_page.md),
[`phs_internal_link()`](https://public-health-scotland.github.io/phsshiny/reference/phs_internal_link.md),
[`phs_navigate_back()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate_back.md),
[`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md),
[`phs_topic()`](https://public-health-scotland.github.io/phsshiny/reference/phs_topic.md)
