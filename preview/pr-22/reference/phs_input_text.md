# Text input

Creates a single-line text input descriptor.

## Usage

``` r
phs_input_text(
  label,
  id = NULL,
  value = "",
  placeholder = NULL,
  rules = NULL,
  help_text = NULL,
  width = NULL,
  visible_when = NULL
)
```

## Arguments

- label:

  Character. Input label shown to users.

- id:

  Character or `NULL`. Input id (unique within its panel).
  Auto-generated from `label` when `NULL`.

- value:

  Character. Default value. Default: `""`.

- placeholder:

  Character or `NULL`. Placeholder text.

- rules:

  Named list of validation rules, or `NULL`. See
  [form_rules](https://code.publichealthscotland.scot/phsshiny/reference/form_rules.md)
  for the supported rules and how to write them. Default: `NULL`.

- help_text:

  Character or `NULL`. Help text rendered below the label, linked via
  `aria-describedby`.

- width:

  Character or `NULL`. CSS width override (e.g. `"50%"`). Default:
  `NULL` (`100%`).

- visible_when:

  Function or `NULL`. Conditional visibility. Receives the current form
  values and returns `TRUE`/`FALSE`.

## Value

A `phs_input_text` descriptor.

## See also

Other inputs:
[`phs_composite_input()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_composite_input.md),
[`phs_input_checkbox()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_checkbox.md),
[`phs_input_checkbox_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_checkbox_group.md),
[`phs_input_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_date.md),
[`phs_input_number()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_number.md),
[`phs_input_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_range.md),
[`phs_input_range_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_range_date.md),
[`phs_input_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select.md),
[`phs_input_select_scoped()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_scoped.md),
[`phs_input_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_search.md),
[`phs_input_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_tree.md),
[`phs_input_textarea()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_textarea.md)
