# Count leaf options in a select-choices structure

Recursively counts atomic (leaf) entries in a flat / grouped / tree
choices object. Used by
[`build_tree_select_inner()`](https://public-health-scotland.github.io/phsshiny/reference/build_tree_select_inner.md)
to decide whether the in-panel search input is worth showing.

## Usage

``` r
count_tree_leaves(choices)
```

## Arguments

- choices:

  Character vector, named list of atomics, nested list, or `NULL`.

## Value

Integer count of leaves.
