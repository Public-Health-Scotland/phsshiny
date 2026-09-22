# Build the bounded filter caption for a KPI card

The KPI equivalent of
[`build_component_filter_caption()`](https://code.publichealthscotland.scot/phsshiny/reference/build_component_filter_caption.md),
reading the same outcome record through the same label lookup. A card is
small and a headline figure is the component most able to mislead, so
the slot is bounded by construction rather than by trimming.

- Two or fewer applied filters:

  Their labels and values are shown, which is the common case and the
  most useful.

- More than two:

  Labels only, so the line cannot grow without limit. The values stay
  reachable through the slot's accessible name and its tooltip.

- A filter that did not narrow this card's data:

  Shown in full, never abbreviated, because that is the case where a
  reader would otherwise be misled about what the number covers.

Substitutable with
[`build_component_filter_caption()`](https://code.publichealthscotland.scot/phsshiny/reference/build_component_filter_caption.md)
at the one call site that builds a caption, so
[`build_data_component_server()`](https://code.publichealthscotland.scot/phsshiny/reference/build_data_component_server.md)
needs no per-component branch.

## Usage

``` r
build_kpi_filter_caption(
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
