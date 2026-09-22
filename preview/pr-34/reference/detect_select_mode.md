# Detect the rendering mode of a `phs_input_select` choices object

The unified select primitive supports three rendering modes, selected
implicitly from the shape of `choices`:

- **flat** - atomic vector (e.g. `c("A", "B")`) or named atomic vector
  (`c(A = "a", B = "b")`). Rendered as a single flat selectize dropdown.

- **grouped** - named list whose elements are atomic vectors (e.g.
  `list(East = c("Fife", "Lothian"), South = c("Ayrshire", "Borders"))`).
  Rendered as a selectize dropdown with `<optgroup>` children.

- **tree** - nested list with at least one list-valued element (e.g.
  `list(East = c("Fife", "Lothian"))`). Rendered as the
  `.phs-tree-select` custom component.

`NULL` or empty choices resolve to `"flat"` (the empty dropdown).

## Usage

``` r
detect_select_mode(choices)
```

## Arguments

- choices:

  Character vector, list, or `NULL`.

## Value

One of `"flat"`, `"grouped"`, or `"tree"`.
