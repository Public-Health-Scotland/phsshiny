# Tree-select filter (hierarchical)

Hierarchical tree-select filter for genuinely tree-shaped choice data.
Use when items have parent / child relationships the user should be able
to expand, collapse, and select across. See
[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md)
for flat / visually-grouped data and
[`phs_filter_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_search.md)
when leaf counts are very high.

## Usage

``` r
phs_filter_select_tree(
  id = NULL,
  column,
  label,
  choices = NULL,
  data = NULL,
  selected = NULL,
  multiple = FALSE,
  all_option = "All",
  search = TRUE,
  expand_level = 1L,
  max_select = NULL,
  max_select_counter = TRUE,
  multi_level = FALSE,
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

  A nested named list; at least one element must itself be a list (or a
  [`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)
  object).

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

- expand_level:

  Integer. Number of tree levels expanded on load. Default: `1L`.

- max_select:

  Integer or `NULL`. Maximum number of items the user may select. `NULL`
  (default) means no limit. Multi-select only. When set, further
  selection is blocked once the cap is reached.

- max_select_counter:

  Logical. Show the `"X / N selected"` counter beside the trigger when
  `max_select` is set. Default: `TRUE`.

- multi_level:

  Logical. Constrain multi-select to a single tree depth at a time -
  selecting an item at a different depth clears the existing selection.
  Useful for "compare N items at the same level" patterns when combined
  with `max_select`. Multi-select only. Default: `FALSE`.

- placeholder:

  Character or `NULL`. Placeholder shown in the trigger button when no
  value is selected. Default: `NULL` (the component falls back to the
  localised default).

- optional:

  Logical. Whether the filter is hidden until the user adds it via the
  panel's "Edit filters" affordance. Default: `FALSE` (always visible).

## Value

A `phs_filter_select_tree` descriptor.

## See also

Other filters:
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_search.md),
[`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md),
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md),
[`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)
