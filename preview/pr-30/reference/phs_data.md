# Declare a dataset an application shows

A declaration names a dataset once, records where it comes from and,
optionally, the contract that describes its shape. Pass the returned
object as the `data` argument of
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
or
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md).
The framework collects every declaration an application holds, reads
each origin once per process, and shares the result across sessions.
Rows are read the first time a component on a page the reader is looking
at asks for them, not when the application is built, and are then held
for every later session on that process.

A zero-argument function is called once per process. A function that
reads something which changes while the application is running will not
see the change until the process restarts, so use a file or pin origin
for data that is refreshed in place.

The data frame a declaration produces is shared by every session and
every component that holds the declaration, so it must be treated as
read-only and never modified in place.

## Usage

``` r
phs_data(
  name,
  source,
  id = NULL,
  contract = NULL,
  role = c("release", "reference", "derived"),
  metadata = NULL
)

is_phs_data(x)
```

## Arguments

- name:

  Character. The human-readable name of the dataset.

- source:

  Where the data comes from: a data frame, a path to an `.rds`, `.csv`
  or `.parquet` file, a zero-argument function returning a data frame,
  or
  [`phs_pin_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_pin_source.md).
  A [`shiny::reactive()`](https://rdrr.io/pkg/shiny/man/reactive.html)
  is refused, because a reactive built when the application is assembled
  cannot be shared across sessions.

- id:

  Character or `NULL`. Identifier used to share the dataset between
  components. Derived from `name` when `NULL`.

- contract:

  A
  [`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
  a path to a contract file, or `NULL`. With `NULL` and a file origin, a
  contract file beside the data (same name, `.contract.yml`) is used
  when one exists, and nothing is required when it does not.

- role:

  Character. `"release"` for the data the publication is about,
  `"reference"` for lookups and geographies, `"derived"` for rollups
  built from a release dataset.

- metadata:

  A
  [`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md)
  record or `NULL`.

- x:

  Any object.

## Value

An object of class `phs_data`.

## See also

[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
which records inside a contract which upstream collection a data product
was built from. Where an application reads its rows from is this
function.

Other data:
[`phs_pin_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_pin_source.md)
