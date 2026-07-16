# Range filter

Creates a numeric range slider filter for continuous data.

## Usage

``` r
phs_filter_range(
  id = NULL,
  column,
  label,
  min,
  max,
  value = c(min, max),
  step = 1,
  optional = FALSE
)
```

## Arguments

- id:

  Character. Filter input ID.

- column:

  Character. Data column name to filter on.

- label:

  Character. Filter label.

- min:

  Numeric. Minimum value.

- max:

  Numeric. Maximum value.

- value:

  Numeric vector of length 2. Default range. Default: `c(min, max)`.

- step:

  Numeric. Step size. Default: `1`.

- optional:

  Logical. Whether the filter is hidden until the user adds it via the
  panel's "Edit filters" affordance. Default: `FALSE`.

## Value

A `phs_filter_range` descriptor.

## See also

Other filters:
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range_date.md),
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
phs_filter_range(
  id = "year_range",
  column = "Year",
  label = "Year Range",
  min = 2020,
  max = 2024,
  value = c(2020, 2024),
  step = 1
)

# Decimal step for continuous data
phs_filter_range(
  id = "age_range",
  column = "Age",
  label = "Age Range",
  min = 0,
  max = 100,
  step = 0.1
)
} # }
```
