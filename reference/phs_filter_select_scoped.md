# Scoped (compound) select filter

A compound select for any data shaped as a group + item-within-group:
the user first picks a *level* (the grouping dimension - e.g. geography
hierarchy levels, time granularities, organisational tiers) and then a
specific value within that level. Renders as a single `<fieldset>` with
two horizontally-connected dropdowns and an arrow connector. The
framework owns the relationship between the two controls so app
producers don't have to wire cascading filters themselves.

## Usage

``` r
phs_filter_select_scoped(
  label,
  data,
  levels,
  id = NULL,
  top_level = NULL,
  all_label = "All",
  selected_level = NULL,
  selected_value = NULL,
  level_label = NULL,
  value_label = NULL,
  multiple = FALSE,
  search = TRUE,
  scope = "global",
  optional = FALSE
)
```

## Arguments

- label:

  Character. The accessible name of the compound control. When
  `level_label` and `value_label` are both `NULL` (the default), `label`
  renders as the visible `<legend>`. When per-input labels are provided,
  `label` is kept as the fieldset's screen-reader-only legend.

- data:

  A data frame. May be record-level (wide-format) or a reference /
  lookup table (long-format) - the shape of `levels` tells the
  descriptor which.

- levels:

  Either a non-empty named character vector mapping level labels to
  columns in `data` (wide-format), or the return value of
  [`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md)
  (long-format).

- id:

  Character or `NULL`. The slot id. When `NULL`, auto-generated from
  `label`.

- top_level:

  Character or `NULL`. When set, prepends a synthesised level to the
  level dropdown (e.g. `"Scotland"` as a single rollup above the actual
  hierarchy). The level has no real values, picking it resolves to the
  no-row-restriction state (slot value `NULL`). Default: `NULL` (no top
  level).

- all_label:

  Character. The label for the aggregate entry that's automatically
  present at every level. Selecting it sets the slot's `value` to `NULL`
  (“no row restriction at this level”). Default: `"All"`.

- selected_level:

  Character or `NULL`. The initial level selection. Defaults to
  `top_level` when set, otherwise to the first entry of `levels`.

- selected_value:

  Character or `NULL`. The initial value selection. `NULL` resolves to
  `all_label`. Must be a real value at `selected_level` if provided.

- level_label:

  Character or `NULL`. Per-input label rendered above the level
  dropdown. When set, the fieldset's visible legend is suppressed (it
  remains available to screen readers). Default: `NULL`. Must be set
  with `value_label` or neither.

- value_label:

  Character or `NULL`. Per-input label rendered above the value
  dropdown. Same pairing rule as `level_label`.

- multiple:

  Logical. Allow multi-value selection at the chosen level. Default:
  `FALSE`.

- search:

  Logical. Show a search box on the value dropdown. The level dropdown
  is always plain. Default: `TRUE`.

- scope:

  Character. `"global"` or `"page"`. Default: `"global"`.

- optional:

  Logical. Hide until the user adds it via the panel's “Edit filters”
  affordance. Default: `FALSE`.

## Value

A `phs_filter_select_scoped` descriptor. Writes a `scoped` slot of shape
`list(level, value)` to `session$userData` via the selection model.

## Details

The descriptor accepts data in either of two natural shapes (record or
lookup)

- Wide-format records (primary):

  Pass record-level data with one column per level. `levels` is a named
  character vector mapping each level's display label to its column in
  `data`:

          levels = c(
            "Health Board" = "hb_name",
            "HSCP"         = "hscp",
            "GP Practice"  = "gp_practice_name"
          )

  Level order in the dropdown is the order in `levels`.

- Long-format lookup:

  Pass a reference / lookup table with one row per `(level, value)`
  pair. Wrap the column references in
  [`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md):

          levels = phs_scoped_lookup(
            level_column = "area_type",
            value_column = "area_name"
          )

  Level order is the order levels first appear in the data, or set it
  explicitly via `phs_scoped_lookup(level_order = ...)`.

Both shapes produce the same scoped slot: `list(level, value)` written
to `session$userData` via the selection model. Downstream components
read it identically.

## See also

[`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md)

Other filters:
[`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md),
[`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md),
[`phs_filter_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range.md),
[`phs_filter_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range_date.md),
[`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md),
[`phs_filter_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_search.md),
[`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md),
[`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md),
[`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md),
[`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Wide-format records (primary model).
practice_records <- data.frame(
  hb_name         = rep("NHS Lothian", 3),
  hscp            = rep("Edinburgh", 3),
  gp_practice_id  = c("70123", "70124", "70125"),
  gp_practice_nm  = c("Sciennes", "Marchmont", "Tollcross"),
  admissions      = c(120, 80, 95)
)
phs_filter_select_scoped(
  label = "Area",
  data = practice_records,
  levels = c(
    "Health Board" = "hb_name",
    "HSCP"         = "hscp",
    "GP Practice"  = "gp_practice_nm"
  ),
  top_level = "Scotland"
)

# Long-format lookup (secondary).
geography_lookup <- data.frame(
  area_type = c("Health Board", "Health Board", "HSCP"),
  area_name = c("NHS Lothian", "NHS Borders", "Edinburgh")
)
phs_filter_select_scoped(
  label = "Area",
  data = geography_lookup,
  levels = phs_scoped_lookup(
    level_column = "area_type",
    value_column = "area_name"
  ),
  top_level = "Scotland"
)
} # }
```
