# Build Filter Caption for Components

Generates a mandatory caption showing which filters are applied to a
specific data component (table, chart, or KPI). Displayed below the
component title to inform users how the data is being filtered.

Covers global, page-scoped AND component-scoped active filters. If a
filter targets a column absent from this component's data, a "not
applied" disclosure is included (governance requirement - active filters
must always be disclosed).

Filter ids are deduplicated across scopes via
[`find_filter_keys()`](https://public-health-scotland.github.io/phsshiny/reference/find_filter_keys.md):
when the same id appears in more than one scope (e.g. a page filter
shadows a global filter of the same name), the more-local scope wins.
This eliminates the historical "Year: ... \| Year: ..." duplication bug.

## Usage

``` r
build_component_filter_caption(
  session,
  page_id,
  component_filters,
  filter_descriptors,
  data_r = NULL,
  component_id = NULL,
  component_filter_descriptors = NULL
)
```

## Arguments

- session:

  Shiny session object.

- page_id:

  Character. The page ID.

- component_filters:

  `"all"`, `NULL`, or character vector of specific filter IDs applied to
  this component.

- filter_descriptors:

  List of filter descriptor objects (page-level).

- data_r:

  Optional reactive or function returning the current data frame. When
  provided, column-missing "not applied" disclosures are generated.
  Default: `NULL` (no column-missing checks).

- component_id:

  Character or `NULL`. When set, component-scoped filters under
  `<component_id>_filter_*` keys are included in the caption alongside
  global / page filters. Default: `NULL`.

- component_filter_descriptors:

  List or `NULL`. Descriptor objects for the component-scoped panel,
  used to look up labels for component-scoped filter ids. Default:
  `NULL`.

## Value

A reactive that returns an HTML tag, or `NULL` if no caption is needed.
