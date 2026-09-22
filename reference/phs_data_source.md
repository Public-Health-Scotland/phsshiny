# Record one source that contributed to a data product

Describes one source feeding into a data product, for example a national
dataset supplying the subject records, or a lookup used to join a code
to a label. Used inside the `sources` field of
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md).

A source is recorded as a code together with the register it belongs to,
rather than the code on its own, because a code without knowing which
register issued it cannot be resolved to what it means, and cannot be
safely compared against a code from a different register that happens to
look the same.

## Usage

``` r
phs_data_source(value, scheme, contribution, label = NULL, landing_page = NULL)
```

## Arguments

- value:

  Character. The source's code exactly as given, for example `"SMR01"`.
  Stored without trimming, case folding (changing the letters' case, for
  example to make two codes compare equal regardless of how each was
  typed), or padding, because normalising it destroys information that
  cannot be recovered later.

- scheme:

  Character. The register or code list that `value` belongs to, for
  example `"phs.ndc"` for a Public Health Scotland National Data
  Catalogue code. Required, because a code without its register cannot
  be resolved or compared later.

- contribution:

  Character. What part this source played in the product. One of
  `"subject"` (the publication is about this source's own records),
  `"linkage"` (record-level joining of person data from this source into
  the product), or `"lookup"` (this source supplies a label for a code,
  rather than any records of its own).

- label:

  Character or `NULL`. A human-readable name for the source, for example
  `"General acute inpatient and day case"`. Default `NULL`.

- landing_page:

  Character or `NULL`. A web address with more information about the
  source itself. Default `NULL`.

## Value

An object of class `phs_data_source`.

## See also

This function records a contract's upstream provenance, the collection a
data product was built from. Where an application reads its rows from is
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md).

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
