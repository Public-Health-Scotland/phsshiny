# Labelled, non-selectable heading inside a tree-select

Wraps a set of child choices under a labelled heading inside a
tree-select dropdown. The heading itself carries no checkbox and cannot
be selected.

Use inside the `choices` of
[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md)
(or
[`phs_input_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select.md))
when you want to separate a branch's children into named groups.

## Usage

``` r
phs_tree_group(label, ...)
```

## Arguments

- label:

  Character. The heading text. Validated as a non-empty string.

- ...:

  Child choices: atomic values (treated as leaves), nested lists
  (treated as sub-branches), or further `phs_tree_group()` objects.

## Value

An S3 object inheriting class `c("phs_tree_group", "phs_choice")`. The
tree renderer recognises this class and emits a
`<li class="phs-tree-group">` heading row before its children.

## See also

[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md)

Other filters:
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_search.md),
[`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md),
[`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md),
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# A "Scotland" branch with labelled groups for its two child kinds.
phs_filter_select(
  id = "geography",
  column = "Area",
  label = "Geography",
  choices = list(
    Scotland = list(
      phs_tree_group(
        "Primary care",
        "Dental care", "Disease screening", "Eye care", "General practice"
      ),
      phs_tree_group(
        "Urgent and unscheduled care",
        "Emergency department", "Minor injuries unit", "Single specialty"
      )
    )
  ),
  multiple = TRUE
)
} # }
```
