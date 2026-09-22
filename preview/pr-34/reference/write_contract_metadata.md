# Generate the machine-readable forms of a contract

A contract (see
[`data_contracts`](https://code.publichealthscotland.scot/phsshiny/reference/data_contracts.md))
is written once, by a person, in a shape meant for a person to read.
This file turns that same contract into forms meant for a machine to
read instead, so nobody has to hand-write either of them.

`write_contract_metadata()` writes a tabular metadata sidecar (a
companion file kept next to the data, describing its shape) using the
W3C's Metadata Vocabulary for Tabular Data
(<https://www.w3.org/TR/tabular-metadata/>), the same standard
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md)
already borrows its type names from. A tool built against that standard,
with no knowledge of phsshiny, can check a data file against the sidecar
directly. UK government guidance on publishing tabular data
(<https://www.gov.uk/guidance/using-csv-file-format>) points publishers
at this same standard, which is also where the sidecar's file name comes
from. The standard's own default location for a file called
`admissions.csv` is `admissions.csv-metadata.json`, beside it in the
same folder.

## Usage

``` r
write_contract_metadata(contract, data_path)
```

## Arguments

- contract:

  A
  [`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
  object.

- data_path:

  Character. The path of the data file the sidecar describes, for
  example `"admissions.csv"`, not the path of the sidecar itself. The
  sidecar is written beside it, at this path with `"-metadata.json"`
  appended, following the standard's own naming convention rather than a
  name supplied by the caller.

## Value

The sidecar's path, invisibly.

## See also

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
