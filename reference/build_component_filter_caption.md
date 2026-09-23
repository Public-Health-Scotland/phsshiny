# Build Filter Caption for Components

Builds the "Filtered by" caption shown under a table or chart, grouped
by scope (all pages, this page, this component) in the order filters
apply. The caption never works out its own answer. It reads the same
`applied` / `skipped` / `failed` outcome that
[`apply_filter_set()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_filter_set.md)
already recorded for each filter, so what it discloses can never drift
from what actually happened to the data. A `skipped` filter (its column
is absent from this component's data) is still shown as "not applied",
because active filters must always be disclosed even when they had no
effect on this dataset. A `failed` filter reads the same way, through
the same wording.

## Usage

``` r
build_component_filter_caption(
  session,
  filter_descriptors,
  outcomes_r = NULL,
  component_filter_descriptors = NULL,
  scope_labels = caption_scope_labels()
)
```

## Arguments

- session:

  Shiny session object.

- filter_descriptors:

  List of page-level filter descriptor objects, used to look up each
  filter's label.

- outcomes_r:

  Reactive returning the per-filter outcome record from
  [`make_filtered_bundle()`](https://code.publichealthscotland.scot/phsshiny/reference/make_filtered_bundle.md),
  or `NULL` when the component holds no data.

- component_filter_descriptors:

  List or `NULL`. Descriptor objects for the component-scoped panel,
  used to label component-scoped filter ids.

- scope_labels:

  Named vector from
  [`caption_scope_labels()`](https://code.publichealthscotland.scot/phsshiny/reference/caption_scope_labels.md),
  naming each scope group.

## Value

A reactive that returns an HTML tag, or `NULL` if no caption is needed.
