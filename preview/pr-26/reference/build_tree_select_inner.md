# Build the inner `.phs-tree-select` component

Constructs the branded select-with-tree control: a trigger `<button>`
plus a hidden panel containing a `role="tree"` checkbox hierarchy.
Shared by the primitive `materialise.phs_input_select` (tree mode) and
the filter `materialise.phs_filter_select` so both render the same
component; each caller wraps this inner tag in its own label/error
stack.

## Usage

``` r
build_tree_select_inner(x, ns, label_id)
```

## Arguments

- x:

  A select descriptor carrying `id`, `label`, `choices`, `selected`,
  `multiple`, optional `all_option`, `placeholder`, `search`,
  `expand_level`, `max_select`. Accepts both `phs_input_select` (tree
  mode) and `phs_filter_select`. Missing tree-specific fields default
  to: no search box, expand first level only, no selection limit.

- ns:

  Namespace function.

- label_id:

  Id of the external `<label>` element, wired to the trigger button and
  tree via `aria-labelledby`.

## Value

An htmltools `<div>` containing the full tree-select control.
