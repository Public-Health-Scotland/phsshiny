# Build tree-select HTML for the `phs-tree-select` custom component

Renders a nested list of choices as a hierarchical tree of `<li>` nodes,
suitable for the `.phs-tree-select` custom component. Two render modes:

- `mode = "multi"` (default):

  Multi-select. Branches render as collapsible groups with a checkbox
  for select-all-descendants; leaves render as checkable options. Native
  multi-select semantics.

- `mode = "single"`:

  Single-select. Leaves render as `role="option"` rows with
  `aria-selected` (no checkbox glyph). Click-to-select replaces the
  current selection (mutual exclusion is native to the listbox role).
  The chrome (trigger button + dropdown panel + search) is shared with
  `"multi"` so the visual padding / sizing / colours don't drift between
  the two modes. Single-select expects a flat (non-hierarchical) choice
  list - branches are not supported in this mode and are rendered as a
  non-interactive heading (informational only).

Shared by the unified `materialise.phs_input_select` (tree mode) and the
legacy form `materialise.phs_input_select`. Kept as a pure HTML builder:
no Shiny, no namespace injection.

## Usage

``` r
build_tree_html(
  tree,
  input_id,
  selected,
  depth = 0,
  max_expand = 1,
  mode = c("multi", "single")
)
```

## Arguments

- tree:

  Nested list. List-valued elements are branches; atomic elements are
  leaves. Names become display labels.

- input_id:

  Fully-qualified input id (used for accessible ids / associations, not
  for Shiny input registration).

- selected:

  Character vector of pre-selected leaf values. For `mode = "single"`
  only the first value is honoured (a single- select can hold one
  selection).

- depth:

  Integer. Current depth level (0 for the top call).

- max_expand:

  Integer. Maximum depth to auto-expand. Nodes at greater depth render
  collapsed.

- mode:

  Character. `"multi"` (default) or `"single"`.

## Value

An htmltools `tagList` of `<li>` tree nodes.
