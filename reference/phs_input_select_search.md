# Search-first select form input (type-ahead combobox)

Form-input mirror of
[`phs_filter_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_search.md).

## Usage

``` r
phs_input_select_search(
  label,
  id = NULL,
  choices = NULL,
  selected = NULL,
  multiple = FALSE,
  placeholder = "Search...",
  show_group_labels = TRUE,
  min_chars = 1L,
  max_results = 50L,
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

- choices:

  Character vector, named list of atomics, or nested list.

- selected:

  Character vector or `NULL`. Pre-selected values.

- multiple:

  Logical. Allow multiple selection. Default: `FALSE`.

- placeholder:

  Character or `NULL`. Placeholder shown when nothing is selected.

- show_group_labels:

  Logical. When `choices` is a named list of vectors, append the group
  label as a suffix on each result item. Default: `TRUE`.

- min_chars:

  Integer. Minimum characters typed before search engages. Default:
  `1L`.

- max_results:

  Integer. Maximum number of search results displayed. Default: `50L`.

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

A `phs_input_select_search` descriptor.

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
[`phs_input_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_tree.md),
[`phs_input_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_text.md),
[`phs_input_textarea()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_textarea.md)
