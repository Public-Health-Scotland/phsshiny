# Describe one column of a data product

Describes a single column, stating what kind of value it holds, whether
a missing value is allowed, and what it means. Used inside the `columns`
argument of
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md).

`required` and `null` use the same names as the W3C's Metadata
Vocabulary for Tabular Data (<https://www.w3.org/TR/tabular-metadata/>),
a published standard for describing the columns of a data file. `type`
does not. The standard's own property for a column's kind of value is
called `datatype`, not `type`. The values `type` accepts are still the
standard's own datatype names (see the `type` argument below), and
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md)
writes them under the standard's own `datatype` property when it
generates a file to that standard.

## Usage

``` r
phs_data_column(
  type,
  required = FALSE,
  null = "",
  description = NULL,
  lookup = NULL
)
```

## Arguments

- type:

  Character. One of `"integer"`, `"number"`, `"string"`, `"date"`,
  `"datetime"`, `"boolean"`, `"gYear"`. Use `"date"` for a calendar date
  with no time of day attached, such as a date of birth or a reporting
  period. Use `"datetime"` for a date and time recorded together, such
  as the exact moment an event was logged. Use `"gYear"` for a single
  calendar year on its own with no month or day attached, such as
  `2023`. A financial year label such as `"2023/24"` is not a single
  calendar year, so it belongs in a `"string"` column instead. The name
  `gYear` is not this package's invention, but XML Schema's (the W3C
  standard for describing a document's structure) own datatype name for
  a year on its own, which the tabular metadata standard adopts as one
  of its own datatype names.

- required:

  Logical. Whether a missing value is refused for this column. Default
  `FALSE`, meaning a missing value is allowed. Matches the standard's
  `required` property, which reads the same way round. A column permits
  a missing value unless it is explicitly marked required.

- null:

  Character vector. The strings that count as missing in this column,
  for example `c("", "NA", "Not known")` when a real extract carries
  more than one marker for a missing value. Default `""`, the empty
  string. Matches the standard's `null` property.

- description:

  Character or `NULL`. A short explanation of what the column holds.
  Default `NULL`.

- lookup:

  A vector of the values the column is allowed to hold, or `NULL` when
  there is no fixed set of allowed values. Default `NULL`.

## Value

An object of class `phs_data_column`.

## See also

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
