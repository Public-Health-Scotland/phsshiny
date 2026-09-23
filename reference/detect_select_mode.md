# Detect the rendering mode of a `phs_input_select` choices object

The unified select primitive always renders as the `.phs-tree-select`
custom component. The shape of `choices` decides how many levels that
component shows:

- **flat** - atomic vector (e.g. `c("A", "B")`) or named atomic vector
  (`c(A = "a", B = "b")`). A single level, every choice listed side by
  side in the dropdown panel.

- **grouped** - named list whose elements are atomic vectors (e.g.
  `list(East = c("Fife", "Lothian"), South = c("Ayrshire", "Borders"))`).
  One collapsible branch per group name, holding that group's choices.

- **tree** - nested list with at least one list-valued element (e.g.
  `list(East = list(Fife = "fife"))`). Collapsible branches to whatever
  depth the list nests.

`NULL` or empty choices resolve to `"flat"`, an empty panel.

## Usage

``` r
detect_select_mode(choices)
```

## Arguments

- choices:

  Character vector, list, or `NULL`.

## Value

One of `"flat"`, `"grouped"`, or `"tree"`.
