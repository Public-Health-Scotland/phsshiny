# Custom filter

Creates a custom filter with user-defined UI and filter logic. This is
an escape hatch for domain-specific filtering that doesn't fit the
standard patterns (select, range, date).

## Usage

``` r
phs_filter_custom(
  id = NULL,
  label,
  ui,
  filter_func,
  column = NULL,
  default_value = FALSE,
  reset_func = NULL,
  optional = FALSE,
  summary_fn = NULL
)
```

## Arguments

- id:

  Character. Filter input ID.

- label:

  Character. Filter label.

- ui:

  Function or htmltools tag. UI for the filter input. If a function,
  receives `ns` (namespace function) as argument and should return
  htmltools tags.

- filter_func:

  Function. Filtering logic with signature `function(df, value)`.
  Receives the data frame and the current filter value, and returns the
  filtered data frame. Must cope with a data frame that already has zero
  rows, because filters run one after another and an earlier filter may
  have already narrowed the data down to nothing. The value reaches
  `filter_func` exactly as the browser sent it, so the function must
  validate whatever shape it relies on.

- column:

  Character or `NULL`. Data column name (optional). Used for
  documentation purposes. Default: `NULL`.

- default_value:

  The value the filter input resets to when Clear or Reset is pressed.
  Should match the initial value in your `ui` function - e.g. `FALSE`
  for a checkbox, `""` for a text input. Default: `FALSE`. See *Reset
  behaviour* for the auto-handled types.

- reset_func:

  Function or `NULL`. Optional explicit reset handler with signature
  `function(session, value)`. Called when the filter is reset; should
  call the appropriate Shiny `updateXxxInput()`. Supply this when
  `default_value` is a type the heuristic doesn't auto-handle (Date,
  POSIXct, factor, list, ...). Default: `NULL` (use the heuristic).

- optional:

  Logical. Whether the filter is hidden until the user adds it via the
  panel's "Edit filters" affordance. Default: `FALSE`.

- summary_fn:

  Function or `NULL`. Called as `summary_fn(value)` to render the
  active-filter summary chip. Returns a character string. When `NULL`,
  the filter contributes no summary chip.

## Value

A `phs_filter_custom` descriptor.

## Reset behaviour

Pressing the per-filter Clear button or the main Reset button restores
the filter input to its declared default. For most cases the framework
figures out which Shiny `updateXxxInput()` to call from the shape of
`default_value` - these types are auto-handled:

- Logical scalar (`TRUE` / `FALSE`) -\> `updateCheckboxInput()`

- Numeric (any length) -\> `updateNumericInput()` on the first element

- Character scalar -\> `updateTextInput()`

- Character vector (length \> 1) -\> `updateSelectInput(selected = ...)`

If your `default_value` doesn't match any of these (e.g. a Date, a
`POSIXct`, a custom S4 object, a list), supply an explicit `reset_func`.
It receives the Shiny `session` and the value to reset to and is
responsible for whichever `updateXxxInput()` call fits the input you
rendered in `ui`.

Without `reset_func`, an unrecognised default-value type produces a
one-time warning at materialise time and the reset is not used for that
filter - the warning states which filter needs a `reset_func`.

## See also

Other filters:
[`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md),
[`phs_filter_range()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_scoped()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_filter_select_tree.md),
[`phs_scoped_lookup()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_scoped_lookup.md),
[`phs_switch()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_switch.md),
[`phs_tree_group()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_tree_group.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Checkbox filter - default_value = FALSE is auto-handled.
phs_filter_custom(
  id = "high_readmissions",
  label = "High Readmission Rate Only",
  default_value = FALSE,
  ui = function(ns) {
    shiny::checkboxInput(ns("high_readmissions"),
      "Show only high readmission rates (>10%)",
      value = FALSE
    )
  },
  filter_func = function(df, value) {
    if (isTRUE(value)) df[df$ReadmissionRate > 10, ] else df
  }
)

# Date filter - default_value is a Date, which the heuristic doesn't
# auto-handle, so supply reset_func explicitly.
phs_filter_custom(
  id = "since",
  label = "Since",
  default_value = as.Date("2020-01-01"),
  ui = function(ns) {
    shiny::dateInput(ns("since"), "Since",
      value = as.Date("2020-01-01")
    )
  },
  filter_func = function(df, value) {
    if (is.null(value)) {
      return(df)
    }
    df[df$AdmissionDate >= value, ]
  },
  reset_func = function(session, value) {
    shiny::updateDateInput(session, "since", value = value)
  }
)
} # }
```
