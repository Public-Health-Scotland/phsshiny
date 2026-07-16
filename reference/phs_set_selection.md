# Set the value of a selection slot

Writes a new value to the slot. For slots that registered an
\`input_id\` and \`input_type\`, dispatches to the appropriate
\`shiny::update\*Input()\` function so the underlying input (and any UI
reading it) updates. For slots without a backing input, currently a
no-op with a warning. Planned refactored components will set their
\`input_id\` / \`input_type\` so programmatic writes work uniformly.

## Usage

``` r
phs_set_selection(id, value, session = shiny::getDefaultReactiveDomain())
```

## Arguments

- id:

  Character. The slot key.

- value:

  The new value. Validated against the slot's registered type.

- session:

  A Shiny session.

## Value

Invisibly returns \`id\`.

## Details

Typical use: a future chart-click handler calling
\`phs_set_selection("global_filter_board", "NHS xxx")\` so the board
filter UI updates and downstream data components re-render.

## See also

Other selection:
[`phs_on_selection_change()`](https://public-health-scotland.github.io/phsshiny/reference/phs_on_selection_change.md),
[`phs_read_selection()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_selection.md)
