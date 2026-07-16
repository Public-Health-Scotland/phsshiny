# Generate an "About the data" page

Creates a `phs_page` descriptor containing information about data
sources, update schedules, and table-level metadata. When
`data_release_history` is non-empty, an "Update history" table sourced
from `meta/phs-data-history.yml` is appended.

A non-empty data-release history is enough to produce the page on its
own - apps that only commit `phs-data-history.yml` but no
`metadata$data_sources` / `data_updated` fields still get an about-data
page populated from the file.

## Usage

``` r
about_data_page(
  pages = list(),
  metadata = list(),
  data_release_history = list()
)
```

## Arguments

- pages:

  List of `phs_page` or `phs_topic` descriptors from the application
  (used to extract table metadata).

- metadata:

  Named list. App-level metadata. Uses `data_sources`, `data_updated`,
  and `update_frequency` fields.

- data_release_history:

  List. Output of
  [`phs_read_data_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_data_history.md).
  Newest first. Default [`list()`](https://rdrr.io/r/base/list.html).

## Value

A `phs_page` descriptor with `id = "about-data"`, or `NULL` if no data
information exists.
