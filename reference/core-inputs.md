# Core input descriptors

Declarative descriptors for the core input primitives. These are inert
S3 objects (plain lists with a class) that carry no Shiny dependencies
and double as the building blocks for
[`phs_form()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form.md)
bodies and filter/control panels.

Every primitive accepts a uniform set of concerns:

- **identity** - `label`, `id` (auto-generated from label when `NULL`)

- **value / choices** - type-appropriate initial state

- **affordances** - `help_text`, `placeholder`, `width` where applicable

- **validation** - optional `rules` list (see
  [`required()`](https://public-health-scotland.github.io/phsshiny/reference/required.md),
  [`max_length()`](https://public-health-scotland.github.io/phsshiny/reference/max_length.md),
  etc.). Rules drive client-side blur validation and a required-asterisk
  in the label.

- **conditional visibility** - optional `visible_when` function.
  Receives the current form values and returns `TRUE`/`FALSE`.

Filter-specific concerns (column binding, default-state detection, chip
summaries) live on top of core inputs in `phs_filter_*()` wrappers.

## Input types

- **phs_input_text** - Single-line text

- **phs_input_textarea** - Multi-line text (with char counter when a
  [`max_length()`](https://public-health-scotland.github.io/phsshiny/reference/max_length.md)
  rule is present)

- **phs_input_number** - Numeric scalar

- **phs_input_checkbox** - Single checkbox (boolean)

- **phs_input_checkbox_group** - Multiple checkboxes

- **phs_input_select** - Dropdown (flat, grouped, or tree) with optional
  search box and `max_select` limit

- **phs_input_date** - Single date picker

- **phs_input_range_date** - Two-date range picker

- **phs_input_range** - Numeric range slider (two handles)
