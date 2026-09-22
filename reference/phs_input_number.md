# Numeric input

Numeric input

## Usage

``` r
phs_input_number(
  label,
  id = NULL,
  value = NULL,
  min = NULL,
  max = NULL,
  step = 1,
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

  Numeric or `NULL`. Default value.

- min:

  Numeric or `NULL`. Minimum.

- max:

  Numeric or `NULL`. Maximum.

- step:

  Numeric. Step increment. Default: `1`.

- rules:

  Named list of validation rules, or `NULL`. See
  [form_rules](https://code.publichealthscotland.scot/phsshiny/reference/form_rules.md)
  for the supported rules and how to write them. Default: `NULL`.

- help_text:

  Character or `NULL`. Help text.

- width:

  Character or `NULL`. CSS width override.

- visible_when:

  Function or `NULL`. Conditional visibility.

## Value

A `phs_input_number` descriptor.

## See also

Other inputs:
[`phs_composite_input()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_composite_input.md),
[`phs_input_checkbox()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_checkbox.md),
[`phs_input_checkbox_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_checkbox_group.md),
[`phs_input_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_date.md),
[`phs_input_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_range.md),
[`phs_input_range_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_range_date.md),
[`phs_input_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select.md),
[`phs_input_select_scoped()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_scoped.md),
[`phs_input_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_search.md),
[`phs_input_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_tree.md),
[`phs_input_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_text.md),
[`phs_input_textarea()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_textarea.md)
