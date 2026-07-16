# Resolve a character vector / named list of choices into (label, value) pairs

Flattens the "flat" shape of choices (atomic vector or named list of
atomics) into parallel `labels` / `values` character vectors. Tree-shape
(nested list) choices are not supported here - the caller should detect
tree mode via
[`detect_select_mode()`](https://public-health-scotland.github.io/phsshiny/reference/detect_select_mode.md)
and pass the nested list directly to
[`build_tree_html()`](https://public-health-scotland.github.io/phsshiny/reference/build_tree_html.md).

## Usage

``` r
resolve_choices(choices)
```

## Arguments

- choices:

  Character vector, named list of atomics, or `NULL`.

## Value

A list with `labels` and `values` character vectors.
