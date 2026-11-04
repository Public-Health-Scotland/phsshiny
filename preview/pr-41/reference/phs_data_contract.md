# Describe a data product as a contract

A contract is a plain description of a data product that holds no data.
It states what the columns are, what one row represents (its grain), the
finest geography the product may be shown at, and whether disclosure
control has been applied. See
[`data_contracts`](https://code.publichealthscotland.scot/phsshiny/reference/data_contracts.md)
for how the constructors fit together.

## Usage

``` r
phs_data_contract(
  name,
  columns,
  grain,
  lowest_geography,
  disclosure_control,
  metadata = NULL,
  accreditation = NULL,
  conforms_to = NULL,
  legal_basis = NULL,
  version = 1L
)
```

## Arguments

- name:

  Character. The name of the data product.

- columns:

  A named list of
  [`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md)
  objects, one per column in the product. The list names are the column
  names, and each name must be used only once. A column name must not
  begin with an underscore, and may only hold letters, digits,
  underscores and percent-encoded characters, with no spaces, the syntax
  the tabular metadata standard requires of a column's `name` property.

- grain:

  Character vector. The column or columns that together identify a
  single row of the data, for example `c("year", "hb_name")` when the
  product holds one row per year per health board. The general term for
  this is a primary key. Every entry must name a column present in
  `columns`, and no column may be named more than once. Use the single
  value `"not_applicable"` when the product has no row-identifying key
  at all, for example a raw event log where two identical rows can both
  be genuine. `"not_applicable"` must appear on its own, not alongside
  column names, and cannot be used when `columns` has a column literally
  named `"not_applicable"`.

- lowest_geography:

  Character. The finest geography the product may be shown at, for
  example `"S08"` for a health board or a data zone code for the
  smallest geography Scotland publishes. This is a rule about how the
  product may be presented, not a statement of which areas the
  underlying data covers, which is why it is not called a coverage or a
  resolution. Use `"not_applicable"` when the product has no geography.
  Required, with no default, so a product with no stated geography is
  visibly missing one rather than silently assumed to have none.

- disclosure_control:

  A
  [`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md)
  object. Required for the same reason as `lowest_geography`.

- metadata:

  A
  [`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md)
  object, or `NULL`. Default `NULL`.

- accreditation:

  A
  [`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md)
  object, or `NULL`. Default `NULL`.

- conforms_to:

  Character vector, or `NULL`. The address of a standard this product's
  data was produced to meet, for example the Code of Practice for
  Statistics. Default `NULL`.

- legal_basis:

  Character vector, or `NULL`. The address of the legislation that
  allows this data to be collected and published. A vector, because the
  power to collect data and the power to publish it are often granted
  separately. Default `NULL`.

- version:

  Integer. The contract version, increased whenever the shape of the
  product changes. Default `1L`.

## Value

An object of class `phs_data_contract`.

## See also

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
