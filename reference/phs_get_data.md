# Get filtered data reactive for custom components

Returns a Shiny reactive expression providing data filtered by the
active page-level filters. Intended for use inside
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
server functions, allowing custom chart or table components to
participate in the same filter system as
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
and
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md).

The framework automatically writes the current page ID into
`session$userData[["phs_page_id"]]` from every chart, table, and KPI
server function, so `page_id` does not need to be supplied manually in
most cases.

## Usage

``` r
phs_get_data(data, session, filters = "all", page_id = NULL)
```

## Arguments

- data:

  Data frame, a function returning a data frame, or a
  [`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
  declaration. The base dataset to filter. A function is the
  reactive-style shape (e.g. `function() { ... }`). Components handed
  the same declaration, or the same data frame, share one read of it,
  and on one page they share one filtered bundle.

- session:

  Shiny session object (the `session` argument inside your
  [`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
  server function).

- filters:

  `"all"` (default) to apply all active page filters, `NULL` to return
  data unfiltered, or a character vector of specific filter IDs to
  apply.

- page_id:

  Character or `NULL`. Which page's filters to read. Leave as `NULL`
  (the default) and the current page is detected automatically, the
  moment this function is called. Set it explicitly only if you want to
  read another page's filters instead of the one this code is running
  on.

## Value

A Shiny reactive expression returning a filtered data frame. Call it
with `data_r()` inside a render function.

## See also

[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
[`phs_get_active_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_active_filters.md)

Other filter-access:
[`phs_get_active_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_active_filters.md),
[`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md),
[`phs_require_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_require_data.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Inside phs_custom() - wire up a plotly chart to page filters
phs_custom(
  ui = function(ns) plotly::plotlyOutput(ns("my_chart")),
  server = function(input, output, session) {
    data_r <- phs_get_data(hospital_data, session)
    output$my_chart <- plotly::renderPlotly({
      plotly::plot_ly(data_r(),
        x = ~Date, y = ~Count,
        type = "scatter", mode = "lines"
      )
    })
  }
)

# Apply only specific page filters
phs_custom(
  ui = function(ns) leaflet::leafletOutput(ns("map")),
  server = function(input, output, session) {
    data_r <- phs_get_data(geo_data, session, filters = c("board"))
    output$map <- leaflet::renderLeaflet({
      leaflet::leaflet(data_r()) |> leaflet::addTiles()
    })
  }
)
} # }
```
