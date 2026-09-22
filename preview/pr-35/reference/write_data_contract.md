# Write and read a contract as a file

A contract (see
[`data_contracts`](https://code.publichealthscotland.scot/phsshiny/reference/data_contracts.md))
is only useful if the side that produces a dataset and the side that
reads it are looking at the same description. Writing the contract to a
file lets it travel with the data. A pipeline writes it once, beside the
file it describes, and every reader loads that same file instead of each
side writing out its own idea of what the data looks like.

`write_data_contract()` saves a contract as a YAML file (a plain-text,
human-readable format for structured data). The file carries a
`contract_version` field recording which version of this file format was
used to write it, so a reader can tell straight away whether it
understands the file in front of it.

`read_data_contract()` loads a file written by `write_data_contract()`
and rebuilds it using the same constructors documented at
[`data_contracts`](https://code.publichealthscotland.scot/phsshiny/reference/data_contracts.md).
Rebuilding through the constructors means their checks run again on
whatever was read, so a file that has been hand-edited into an invalid
shape is rejected on read, rather than causing a confusing failure
somewhere else later on.

Writing the same contract twice always produces byte-identical files.
Fields are written in a fixed order, so that comparing two versions of a
contract in a code review shows only the changes that were actually
made. Columns keep the order they were supplied in, rather than being
sorted, because column order is itself part of what a contract says. A
later reader can match a data file's columns to this contract's columns
by position, not only by name.

## Usage

``` r
write_data_contract(contract, path)

read_data_contract(path)
```

## Arguments

- contract:

  A
  [`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
  object.

- path:

  Character. Where to write the file, for example
  `"admissions.contract.yml"`.

## Value

`write_data_contract()` returns `path`, invisibly.

`read_data_contract()` returns the rebuilt `phs_data_contract` object.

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
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md)
