# Require non-empty data inside a reactive

Guards a render block against `NULL` / zero-row data. Renders a
user-facing message (via
[`validate`](https://rdrr.io/pkg/shiny/man/validate.html) /
[`need`](https://rdrr.io/pkg/shiny/man/validate.html)) and stops further
evaluation when the guard fires. Centralises the empty-data model so
chart / KPI / custom render functions don't need their own guards.

## Usage

``` r
phs_require_data(data, message = "No data matches the current filters.")
```

## Arguments

- data:

  A data frame, or `NULL`. Typically the result of calling a
  filtered-data reactive: `phs_require_data(get_data())`.

- message:

  Character. Message shown to the user when `data` is `NULL` or has zero
  rows. Defaults to a generic filter-aware message.

## Value

Invisibly `TRUE` when data is non-empty. Otherwise the call
short-circuits the surrounding reactive via
`shiny::req(FALSE, cancelOutput = TRUE)` after registering the
user-facing message, so no further code in the block runs.

## See also

[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`validate`](https://rdrr.io/pkg/shiny/man/validate.html)

Other filter-access:
[`phs_get_active_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_active_filters.md),
[`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md),
[`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_chart(
  data = my_data,
  render_func = function(data) {
    phs_require_data(data) # exit cleanly if filtered to zero rows
    ggplot2::ggplot(data, ggplot2::aes(x, y)) +
      ggplot2::geom_line()
  }
)
} # }
```
