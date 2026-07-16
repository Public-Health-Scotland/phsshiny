# Long-format lookup spec for `phs_filter_select_scoped`

Adapter that lets a long-format lookup table (one row per
`(level, value)` pair) be used as the `levels` argument of
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md).
Wide-format record-level data is the primary descriptor shape so this
helper is secondary for reference / lookup tables.

## Usage

``` r
phs_scoped_lookup(level_column, value_column, level_order = NULL)
```

## Arguments

- level_column:

  Character. Column in the descriptor's `data` that holds the level
  identifier on each row (e.g. `"area_type"`).

- value_column:

  Character. Column that holds the selectable value on each row (e.g.
  `"area_name"`).

- level_order:

  Character vector or `NULL`. Order in which the levels appear in the
  level dropdown. Defaults to first-appearance order in the descriptor's
  `data`.

## Value

An S3 object of class `"phs_scoped_lookup"` that
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md)
recognises as a long-format spec.

## See also

[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md)

Other filters:
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_search.md),
[`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md),
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md),
[`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_filter_select_scoped(
  label = "Area",
  data = geography_lookup,
  levels = phs_scoped_lookup(
    level_column = "area_type",
    value_column = "area_name"
  )
)
} # }
```
