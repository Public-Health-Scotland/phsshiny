# Index filter descriptors by id

Collects the descriptors that can explain a filter id, in the order
their scopes are resolved.

- Global:

  Read from `session$userData$global_filter_descriptors`, set once by
  `build_app_core`. Visible to every page.

- Page:

  Passed in through `filter_descriptors`. `session$userData` is
  deliberately not a lookup source for these because it is shared across
  all page module sessions, so another page's panel server may have
  overwritten it before this runs.

- Component:

  Passed in through `component_filter_descriptors`, so a
  component-scoped filter is named rather than shown as a bare id.

## Usage

``` r
build_filter_descriptor_map(
  session,
  filter_descriptors,
  component_filter_descriptors = NULL
)
```

## Arguments

- session:

  Shiny session object.

- filter_descriptors:

  List of page-level filter descriptor objects.

- component_filter_descriptors:

  List or `NULL`. Descriptor objects for a component-scoped panel.

## Value

A named list of descriptors, keyed by filter id. Empty when nothing is
declared.
