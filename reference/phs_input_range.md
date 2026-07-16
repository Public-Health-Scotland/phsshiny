# Numeric range slider

Numeric range slider

## Usage

``` r
phs_input_range(
  label,
  id = NULL,
  value = NULL,
  min,
  max,
  step = NULL,
  rules = NULL,
  help_text = NULL,
  width = NULL,
  visible_when = NULL
)
```

## Arguments

- label:

  Character. Input label.

- id:

  Character or `NULL`. Input id.

- value:

  Numeric of length 2. Default selection. Defaults to `c(min, max)`
  (filter "all" state).

- min:

  Numeric. Slider minimum.

- max:

  Numeric. Slider maximum.

- step:

  Numeric or `NULL`. Step increment. Default `NULL` (Shiny picks a
  sensible default).

- rules:

  List of validation rules or `NULL`. Default: `NULL`.

- help_text:

  Character or `NULL`. Help text.

- width:

  Character or `NULL`. CSS width override.

- visible_when:

  Function or `NULL`. Conditional visibility.

## Value

A `phs_input_range` descriptor.

## See also

Other inputs:
[`phs_composite_input()`](https://public-health-scotland.github.io/phsshiny/reference/phs_composite_input.md),
[`phs_input_checkbox()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_checkbox.md),
[`phs_input_checkbox_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_checkbox_group.md),
[`phs_input_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_date.md),
[`phs_input_number()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_number.md),
[`phs_input_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_range_date.md),
[`phs_input_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select.md),
[`phs_input_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select_scoped.md),
[`phs_input_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select_search.md),
[`phs_input_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select_tree.md),
[`phs_input_text()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_text.md),
[`phs_input_textarea()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_textarea.md)
