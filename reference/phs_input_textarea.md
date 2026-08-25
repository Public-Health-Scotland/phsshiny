# Textarea input

Creates a multi-line text input descriptor. If a
[`max_length()`](https://code.publichealthscotland.scot/phsshiny/reference/max_length.md)
rule is supplied, the materialised widget includes a live character
counter.

## Usage

``` r
phs_input_textarea(
  label,
  id = NULL,
  value = "",
  placeholder = NULL,
  rows = 4L,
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

  Character. Default value.

- placeholder:

  Character or `NULL`. Placeholder text.

- rows:

  Integer. Visible rows. Default: `4L`.

- rules:

  List of validation rules or `NULL`. Default: `NULL`.

- help_text:

  Character or `NULL`. Help text.

- width:

  Character or `NULL`. CSS width override.

- visible_when:

  Function or `NULL`. Conditional visibility.

## Value

A `phs_input_textarea` descriptor.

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
[`phs_input_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_text.md)
