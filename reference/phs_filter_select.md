# Select filter

Creates a select / dropdown filter that matches values in a data column.
Supports single or multiple selection.

For multi-select with `all_option`, the "All" label is rendered as a
**tree branch** wrapping the choices as children. Native tree-checkbox
semantics handle the parent \<-\> descendants linking - clicking the
"All" branch checks every leaf, unchecking any leaf flips the branch to
an indeterminate state. When every leaf is checked, the filter applies
no restriction.

For single-select, `all_option` is silently ignored - a single-select
filter is exclusionary by definition (the user must pick exactly one
value), so a generic "show everything" option doesn't fit. Use
`multiple = TRUE` if you need an "all" affordance, or
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md)
when the need is to toggle options (an aggregation / faceting concern,
not a filter concern).

## Usage

``` r
phs_filter_select(
  id = NULL,
  column,
  label,
  choices = NULL,
  data = NULL,
  selected = NULL,
  multiple = FALSE,
  all_option = "All",
  search = TRUE,
  max_select = NULL,
  max_select_counter = TRUE,
  placeholder = NULL,
  optional = FALSE
)
```

## Arguments

- id:

  Character. Filter input ID (unique within page). Used in URL query
  parameters and for opting in/out of filters.

- column:

  Character. Data column name to filter on. Must match a column in the
  data passed to tables/charts/KPIs.

- label:

  Character. Filter label displayed to users.

- choices:

  Character vector or named character vector, or `NULL`. If named, names
  are shown to users and values are matched against data. If `NULL`,
  `data` must be provided and choices are derived from the unique sorted
  non-NA values in `column`. Can also be computed dynamically, e.g.
  `choices = unique(sort(my_data$Board))`.

- data:

  Data frame or `NULL`. When `choices` is `NULL`, unique sorted values
  from `data[[column]]` are used as choices. Ignored when `choices` is
  provided.

- selected:

  Character or `NULL`. Default selection(s). When `NULL`:

  - Multi-select: defaults to all choices (no rows excluded).

  - Single-select: defaults to the first choice.

  Supplying an explicit `selected` sets the documented default for the
  per-filter Clear button - pressing Clear restores this value.

- multiple:

  Logical. Allow multiple selections? Default: `FALSE`.

- all_option:

  Character or `NULL`. Multi-select only. Label for an "All" branch
  wrapping the choices: selecting it checks every leaf (which equals "no
  filter applied"). Silently ignored for single-select. Default:
  `"All"`.

- search:

  Logical. Show a search box inside the dropdown panel. The box is
  auto-suppressed for short lists (5 or fewer leaves) so it doesn't
  clutter small filters; set `search = FALSE` to force-hide it on longer
  lists. Default: `TRUE`.

- max_select:

  Integer or `NULL`. Maximum number of items the user may select. `NULL`
  (default) means no limit. Multi-select only. When set, further
  selection is blocked once the cap is reached.

- max_select_counter:

  Logical. Show the `"X / N selected"` counter beside the trigger when
  `max_select` is set. Default: `TRUE`.

- placeholder:

  Character or `NULL`. Placeholder shown in the trigger button when no
  value is selected. Default: `NULL` (the component falls back to the
  localised default).

- optional:

  Logical. Whether the filter is hidden until the user adds it via the
  panel's "Edit filters" affordance. Default: `FALSE` (always visible).

## Value

A `phs_filter_select` descriptor.

## Choice shapes

`choices` accepts two shapes. The shape determines how the dropdown
renders, semantics stay flat in both cases.

- Flat:

  A character vector, optionally named. Renders as a list of leaves with
  no nesting. Example: `c("A", "B", "C")`.

- Grouped:

  A named list of character vectors. Group names render as
  non-selectable branch headings; values become leaves under each
  branch. Example:
  `list(East = c("Fife", "Lothian"), South = "Borders")`.

Hierarchical (tree) data requires
[`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md),
which exposes tree-only options like `expand_level` and `multi_level`
and supports
[`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)
headings.

## See also

[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md),
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md)
for view-mode toggles (aggregation / facet).

Other filters:
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_search.md),
[`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md),
[`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md),
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md),
[`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Auto-derive choices from data (unique sorted values of the column)
phs_filter_select(
  id = "board",
  column = "Board",
  label = "NHS Board",
  data = hospital_data # choices derived from unique(hospital_data$Board)
)

# Multi-select with "All" branch (the default for multiple = TRUE).
# Selecting "All boards" checks every child; unchecking any leaf marks
# the branch indeterminate. With every leaf checked, no rows are excluded.
phs_filter_select(
  id = "board",
  column = "Board",
  label = "NHS Board",
  choices = c("NHS Ayrshire and Arran", "NHS Borders", "NHS Shetland"),
  multiple = TRUE,
  all_option = "All boards"
)

# Single-select: pick exactly one value. all_option is ignored here
phs_filter_select(
  id = "metric",
  column = "Metric",
  label = "Metric",
  choices = c("Admissions", "Bed days", "Length of stay"),
  selected = "Admissions"
)

# Named choices (display label vs stored value)
phs_filter_select(
  id = "region",
  column = "Region_Code",
  label = "Region",
  choices = c("East" = "E", "West" = "W", "North" = "N", "South" = "S")
)
} # }
```
