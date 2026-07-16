# Filter Descriptors

Declarative filter descriptors for data explorer pages. Filters follow
the same descriptor pattern as content descriptors and automatically
bind to data-displaying components (tables, charts, KPIs) on the page.

All filters store their state in the session.

## Filter Types

The select family is split into variants that are chosen by the shape of
the choice data.

- **phs_filter_select** - Flat dropdown (\>50 options). Accepts a
  vector, named vector, or named list of vectors (visual grouping with
  flat semantics).

- **phs_filter_select_tree** - Hierarchical tree-select for genuine
  tree-shaped data, supporting `expand_level`, `multi_level`, and
  [`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)
  headings.

- **phs_filter_select_search** - Type-ahead / search-first selector for
  very high option counts (50+).

- **phs_filter_range** - Numeric range (min/max number inputs). Inactive
  when the range spans the full declared min/max.

- **phs_filter_range_date** - Date range picker.

- **phs_filter_custom** - Custom filter with user-defined UI and
  `filter_func` - an optional `reset_func` owns the reset behaviour for
  non-trivial input types.

## Selection model

Every filter materialiser registers a typed selection slot via
[`phs_register_slot()`](https://public-health-scotland.github.io/phsshiny/reference/phs_register_slot.md)
alongside its reactive in `session$userData`. Framework code (and future
drill-down handlers) should read through
[`phs_read_selection()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_selection.md)
/
[`phs_set_selection()`](https://public-health-scotland.github.io/phsshiny/reference/phs_set_selection.md)
/
[`phs_on_selection_change()`](https://public-health-scotland.github.io/phsshiny/reference/phs_on_selection_change.md)
rather than touching raw `session$userData` keys directly.

## Default values and Clear / Reset semantics

Every descriptor has a *documented default* that the per-filter Clear
button restores to: `selected` for select-family filters, `value` for
range filters, `default_value` for custom. Two distinct ideas behind the
filter UI:

- *No filter applied* - the value doesn't restrict any rows. For
  multi-select this is "every choice selected"; for range / date range
  it's "value spans the full declared bounds"; for custom it's
  `identical(value, default_value)`.

- *Value equals default* - the input matches the documented default and
  Clear has nothing to revert to. Drives Clear / Reset button visibility
  on a per-filter basis.

These can disagree: `phs_filter_select(..., selected = "2024")`
represents a filter (not no-filter) but Clear can only restore "2024".

## Automatic Binding

When filters are defined in a `phs_control_panel`, they automatically
apply to all data components on the page:

- [`phs_table()`](https://public-health-scotland.github.io/phsshiny/reference/phs_table.md) -
  Rows filtered before display

- [`phs_chart()`](https://public-health-scotland.github.io/phsshiny/reference/phs_chart.md) -
  Data filtered before plotting

- [`phs_kpi()`](https://public-health-scotland.github.io/phsshiny/reference/phs_kpi.md) -
  Values computed from filtered data

Components can opt out or select specific filters:

    phs_table(data)  # Apply all filters (default)
    phs_table(data, filters = c("board", "year"))  # Apply specific filters
    phs_table(data, filters = NULL)  # Disable all filters

## Filter Captions

Every data component shows a "Filtered by: ..." caption listing the
active filters at all times (governance / transparency). Captions cover
**global, page-scoped, and component-scoped** filters - a chart with its
own `controls = phs_control_panel(...)` discloses every filter that
touched its data. Filter ids are deduplicated across scopes (most- local
wins) so a like-named filter never appears twice in the same caption.
