# Get active filter values

Retrieves current values of all active filters for a page. Returns both
global-scope and page-scope active filter values. Useful for custom
server logic that needs to access filter state.

## Usage

``` r
phs_get_active_filters(session, page_id = NULL)
```

## Arguments

- session:

  Shiny session object.

- page_id:

  Character or `NULL`. The page ID to scope filter reads. If `NULL`,
  returns only global-scope filters. Default: `NULL`.

## Value

Named list of filter values (filter ID -\> value).

## Details

Filters are found through the registry every materialiser writes to, so
a page whose id is `"global"` keeps its own scope.

## See also

Other filter-access:
[`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md),
[`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md),
[`phs_require_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_require_data.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# In server function
server <- function(input, output, session) {
  active_filters <- phs_get_active_filters(session, page_id = "summary")
  # active_filters = list(board = "NHS Lothian", year_range = c(2021, 2023))
}
} # }
```
