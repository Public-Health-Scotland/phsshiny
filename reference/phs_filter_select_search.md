# Search-first select filter (type-ahead combobox)

Select filter optimised for very high option counts, forces search on.

## Usage

``` r
phs_filter_select_search(
  id = NULL,
  column,
  label,
  choices = NULL,
  data = NULL,
  selected = NULL,
  multiple = FALSE,
  all_option = NULL,
  show_group_labels = TRUE,
  min_chars = 1L,
  max_results = 50L,
  placeholder = "Search...",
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

- show_group_labels:

  Logical. When `choices` is a named list of vectors, append the group
  label as a suffix on each result item. Default: `TRUE`.

- min_chars:

  Integer. Minimum characters typed before search results begin
  populating. Default: `1L`.

- max_results:

  Integer. Maximum number of search results displayed. Default: `50L`.

- placeholder:

  Character or `NULL`. Placeholder shown in the trigger button when no
  value is selected. Default: `NULL` (the component falls back to the
  localised default).

- optional:

  Logical. Whether the filter is hidden until the user adds it via the
  panel's "Edit filters" affordance. Default: `FALSE` (always visible).

## Value

A `phs_filter_select_search` descriptor.

## See also

Other filters:
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md),
[`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md),
[`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md),
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md),
[`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)
