# Select (dropdown) input

Unified select primitive supporting three rendering modes, chosen
implicitly from the shape of `choices`:

- **flat** - atomic vector (named or unnamed). Renders as a flat
  selectize dropdown.

- **grouped** - named list whose elements are atomic vectors. Renders as
  selectize with `<optgroup>` headings.

- **tree** - nested list with at least one list-valued element. Renders
  as the `.phs-tree-select` custom component with collapsible branches.

See
[`detect_select_mode`](https://code.publichealthscotland.scot/phsshiny/reference/detect_select_mode.md)
for the detection rule.

## Usage

``` r
phs_input_select(
  label,
  id = NULL,
  choices = NULL,
  selected = NULL,
  multiple = FALSE,
  placeholder = NULL,
  all_option = NULL,
  search = TRUE,
  max_select = NULL,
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

- all_option:

  Character or `NULL`. Multi-select only. Label for an "All" tree branch
  wrapping the choices: native parent \<-\> children checkbox
  propagation handles the "branch checked = all leaves checked = no
  filter" interaction. Silently ignored on single-select, the
  constructor still accepts the argument so that filter subclasses can
  pass it through unchanged.

- search:

  Logical. Show a search box inside the dropdown panel. Default: `TRUE`.

- max_select:

  Integer or `NULL`. Maximum number of items the user may select. `NULL`
  (default) means no limit. When set, the widget displays a
  `"X / N selected"` progress counter and disables further selection
  once the limit is reached.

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

A `phs_input_select` descriptor.

## See also

Other inputs:
[`phs_composite_input()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_composite_input.md),
[`phs_input_checkbox()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_checkbox.md),
[`phs_input_checkbox_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_checkbox_group.md),
[`phs_input_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_date.md),
[`phs_input_number()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_number.md),
[`phs_input_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_range.md),
[`phs_input_range_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_range_date.md),
[`phs_input_select_scoped()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_scoped.md),
[`phs_input_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_search.md),
[`phs_input_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_tree.md),
[`phs_input_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_text.md),
[`phs_input_textarea()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_textarea.md)
