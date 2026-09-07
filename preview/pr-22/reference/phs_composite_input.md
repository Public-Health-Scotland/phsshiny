# Composite input

A grouped descriptor that renders multiple input sub-fields as a single
visual unit (a labelled fieldset). Values are collected as a named list
keyed by the composite id. Children must be core input descriptors
(`phs_input_*`).

## Usage

``` r
phs_composite_input(
  label,
  ...,
  id = NULL,
  layout = "columns",
  columns = 2L,
  rules = NULL,
  visible_when = NULL
)
```

## Arguments

- label:

  Character. Group label displayed above the sub-fields.

- ...:

  `phs_input_*` descriptors for the sub-fields.

- id:

  Character or `NULL`. Composite id. Auto-generated from `label` when
  `NULL`.

- layout:

  Character. Sub-field layout: `"rows"` (vertical stack - each child
  becomes a row) or `"columns"` (side-by-side - each child becomes a
  column). Default: `"columns"`.

- columns:

  Integer (1-4). Number of columns when `layout = "columns"`. Default:
  `2L`.

- rules:

  Named list of validation rules, or `NULL`. See
  [form_rules](https://code.publichealthscotland.scot/phsshiny/reference/form_rules.md).
  Composite-level (cross-field) validation.

- visible_when:

  Function or `NULL`. Conditional visibility.

## Value

A `phs_composite_input` descriptor.

## Lifecycle

**Experimental.** Form rendering and client-side validation are stable.
The submission back-end (server-side validation, uploads, multi-step
state retention) is still under active development. Forms are suitable
for prototypes but not testing or production.

## See also

Other inputs:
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
[`phs_input_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_text.md),
[`phs_input_textarea()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_textarea.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_composite_input("Refresh schedule",
  phs_input_select("Frequency",
    choices = c("Daily", "Weekly", "Monthly")
  ),
  phs_input_select("Day",
    choices = c("Monday", "Tuesday", "Wednesday")
  ),
  phs_input_text("Time", placeholder = "HH:MM"),
  layout = "columns", columns = 3
)
} # }
```
