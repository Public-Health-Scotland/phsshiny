# Build Filter Caption for Components

Builds the "Filtered by" caption shown under a table, chart, or KPI,
covering global, page-scoped, and component-scoped filters together. The
caption never works out its own answer - it reads the same `applied` /
`skipped` / `failed` outcome that
[`apply_filter_set()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_filter_set.md)
already recorded for each filter, so what it discloses can never drift
from what actually happened to the data. A `skipped` filter (its column
is absent from this component's data) is still shown as "not applied",
because active filters must always be disclosed even when they had no
effect on this dataset. A `failed` filter is shown separately and never
hidden.

## Usage

``` r
build_component_filter_caption(
  session,
  component_filters,
  filter_descriptors,
  outcomes_r = NULL,
  component_filter_descriptors = NULL
)
```

## Arguments

- session:

  Shiny session object.

- component_filters:

  `"all"`, or a character vector of filter ids applied to this
  component. `NULL` means no caption is shown.

- filter_descriptors:

  List of page-level filter descriptor objects, used to look up each
  filter's label.

- outcomes_r:

  Reactive returning the per-filter outcome record from
  [`make_filtered_bundle()`](https://code.publichealthscotland.scot/phsshiny/reference/make_filtered_bundle.md),
  or `NULL` when the component holds no data. See
  [`build_data_component_server()`](https://code.publichealthscotland.scot/phsshiny/reference/build_data_component_server.md)
  for the one case where a component's own filters narrow its data but
  no caption is shown at all.

- component_filter_descriptors:

  List or `NULL`. Descriptor objects for the component-scoped panel,
  used to label component-scoped filter ids.

## Value

A reactive that returns an HTML tag, or `NULL` if no caption is needed.
