# Register a selection slot

Records metadata about a selection slot - its type, scope, default
value, and (optionally) the underlying Shiny input that backs it. Called
by filter / switch / input materialisers alongside their existing
\`session\$userData\` reactive registration. Adding the registration
does not change how the slot's value is computed today, it provides
typed metadata that the rest of the framework (and future features such
as drill-down or URL state) can rely on.

## Usage

``` r
phs_register_slot(
  id,
  type,
  scope,
  default = NULL,
  input_id = NULL,
  input_type = NULL,
  session = shiny::getDefaultReactiveDomain()
)
```

## Arguments

- id:

  Character. The slot key. By convention this matches the
  \`session\$userData\` key used by the slot's backing reactive (e.g.
  \`"global_filter_board"\`, \`"page1_filter_board"\`,
  \`"comp_xyz_filter_board"\`).

- type:

  Character. One of \`"flat"\`, \`"scoped"\`, \`"range"\`, \`"custom"\`.

- scope:

  Character. One of \`"global"\`, \`"page"\`, \`"component"\`.

- default:

  The slot's default value, used as the fall-back when the slot has no
  registered reactive or it evaluates to \`NULL\`.

- input_id:

  Optional character. The connected Shiny input ID. Used by
  \`phs_set_selection()\` to call the appropriate \`update\*Input()\`
  function.

- input_type:

  Optional character. One of \`r paste0("\`", .KNOWN_INPUT_TYPES, "\`",
  collapse = ", ")\`. Selects which update function
  \`phs_set_selection()\` dispatches to.

- session:

  A Shiny session. Defaults to the current reactive domain.

## Value

Invisibly returns \`id\`.
