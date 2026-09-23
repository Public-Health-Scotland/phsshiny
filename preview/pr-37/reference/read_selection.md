# Read the current value of a selection slot

Retrieves the slot's current value by evaluating its registered reactive
in \`session\$userData\`. Safe to call from inside other reactives with
dependencies tracked.

## Usage

``` r
read_selection(id, default = NULL, session = shiny::getDefaultReactiveDomain())
```

## Arguments

- id:

  Character. The slot key.

- default:

  A value to return when the slot has no registered reactive or it
  evaluates to \`NULL\`. Falls back to the registered slot's \`default\`
  (from \`register_slot()\`) when omitted.

- session:

  A Shiny session.

## Value

The slot's current value, or \`default\` if unavailable.

## See also

Other selection:
[`on_selection_change()`](https://code.publichealthscotland.scot/phsshiny/reference/on_selection_change.md),
[`set_selection()`](https://code.publichealthscotland.scot/phsshiny/reference/set_selection.md)
