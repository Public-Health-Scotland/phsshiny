# Level + value scope form input (compound select)

Form-input mirror of
[`phs_filter_select_scoped()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_scoped.md).
Same API: wide-format `levels = c(label = column)` for record-level
data, or
[`phs_scoped_lookup()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_scoped_lookup.md)
for long-format lookup tables.

## Usage

``` r
phs_input_select_scoped(
  label,
  data,
  levels,
  id = NULL,
  top_level = NULL,
  all_label = "All",
  selected_level = NULL,
  selected_value = NULL,
  level_label = NULL,
  value_label = NULL,
  multiple = FALSE,
  search = TRUE,
  rules = NULL,
  help_text = NULL,
  width = NULL,
  visible_when = NULL
)
```

## Arguments

- label:

  Character. The accessible name of the compound control. When
  `level_label` and `value_label` are both `NULL` (the default), `label`
  renders as the visible `<legend>`. When per-input labels are provided,
  `label` is kept as the fieldset's screen-reader-only legend.

- data:

  A data frame. May be record-level (wide-format) or a reference /
  lookup table (long-format) - the shape of `levels` tells the
  descriptor which.

- levels:

  Either a non-empty named character vector mapping level labels to
  columns in `data` (wide-format), or the return value of
  [`phs_scoped_lookup()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_scoped_lookup.md)
  (long-format).

- id:

  Character or `NULL`. The slot id. When `NULL`, auto-generated from
  `label`.

- top_level:

  Character or `NULL`. When set, prepends a synthesised level to the
  level dropdown (e.g. `"Scotland"` as a single rollup above the actual
  hierarchy). The level has no real values, picking it resolves to the
  no-row-restriction state (slot value `NULL`). Default: `NULL` (no top
  level).

- all_label:

  Character. The label for the aggregate entry that's automatically
  present at every level. Selecting it sets the slot's `value` to `NULL`
  (“no row restriction at this level”). Default: `"All"`.

- selected_level:

  Character or `NULL`. The initial level selection. Defaults to
  `top_level` when set, otherwise to the first entry of `levels`.

- selected_value:

  Character or `NULL`. The initial value selection. `NULL` resolves to
  `all_label`. Must be a real value at `selected_level` if provided.

- level_label:

  Character or `NULL`. Per-input label rendered above the level
  dropdown. When set, the fieldset's visible legend is suppressed (it
  remains available to screen readers). Default: `NULL`. Must be set
  with `value_label` or neither.

- value_label:

  Character or `NULL`. Per-input label rendered above the value
  dropdown. Same pairing rule as `level_label`.

- multiple:

  Logical. Allow multi-value selection at the chosen level. Default:
  `FALSE`.

- search:

  Logical. Show a search box on the value dropdown. The level dropdown
  is always plain. Default: `TRUE`.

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

A `phs_input_select_scoped` descriptor.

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
[`phs_input_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_search.md),
[`phs_input_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_tree.md),
[`phs_input_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_text.md),
[`phs_input_textarea()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_textarea.md)
