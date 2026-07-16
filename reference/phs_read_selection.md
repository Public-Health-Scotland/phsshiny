# Read the current value of a selection slot

Retrieves the slot's current value by evaluating its registered reactive
in \`session\$userData\`. Safe to call from inside other reactives with
dependencies tracked.

## Usage

``` r
phs_read_selection(
  id,
  default = NULL,
  session = shiny::getDefaultReactiveDomain()
)
```

## Arguments

- id:

  Character. The slot key.

- default:

  A value to return when the slot has no registered reactive or it
  evaluates to \`NULL\`. Falls back to the registered slot's \`default\`
  (from \`phs_register_slot()\`) when omitted.

- session:

  A Shiny session.

## Value

The slot's current value, or \`default\` if unavailable.

## See also

Other selection:
[`phs_on_selection_change()`](https://public-health-scotland.github.io/phsshiny/reference/phs_on_selection_change.md),
[`phs_set_selection()`](https://public-health-scotland.github.io/phsshiny/reference/phs_set_selection.md)
