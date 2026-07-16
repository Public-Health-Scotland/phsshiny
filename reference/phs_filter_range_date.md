# Date range filter

Creates a date range picker filter for date columns.

## Usage

``` r
phs_filter_range_date(
  id = NULL,
  column,
  label,
  start,
  end,
  value = c(start, end),
  optional = FALSE
)
```

## Arguments

- id:

  Character. Filter input ID.

- column:

  Character. Data column name to filter on (Date or character).

- label:

  Character. Filter label.

- start:

  Date or character. Start date (coerced to Date if character).

- end:

  Date or character. End date (coerced to Date if character).

- value:

  Date vector of length 2 or `NULL`. Default range. Default:
  `c(start, end)`.

- optional:

  Logical. Whether the filter is hidden until the user adds it via the
  panel's "Edit filters" affordance. Default: `FALSE`.

## Value

A `phs_filter_range_date` descriptor.

## See also

Other filters:
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range.md),
[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_search.md),
[`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md),
[`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md),
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md),
[`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_filter_range_date(
  id = "admission_dates",
  column = "Admission_Date",
  label = "Admission Date Range",
  start = as.Date("2020-01-01"),
  end = as.Date("2024-12-31")
)

# Using character dates (auto-converted)
phs_filter_range_date(
  id = "dates",
  column = "Date",
  label = "Date Range",
  start = "2020-01-01",
  end = "2024-12-31"
)
} # }
```
