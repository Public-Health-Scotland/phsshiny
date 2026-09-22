# Record the designation of a data product

States which designation a data product carries, and the issuer. Carried
by
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md).

The active designations supported are those set out by the UK Statistics
Authority's Office for Statistics Regulation in the Code of Practice for
Statistics (<https://code.statisticsauthority.gov.uk/the-code/>).
Official statistics is the umbrella category the Code describes, and
accredited official statistics and official statistics in development
are both subsets of it. The fourth value, `"not_official_statistics"`,
is not a designation from the Code, but a specific note that it's
absent.

## Usage

``` r
phs_accreditation(designation, issuer = NULL, date = NULL)
```

## Arguments

- designation:

  Character. One of `"accredited_official_statistics"` (a subset of
  official statistics, independently reviewed and confirmed against the
  Code of Practice for Statistics, formerly called National Statistics),
  `"official_statistics"`, `"official_statistics_in_development"` (a
  subset of official statistics still being tested with users, formerly
  called experimental statistics), or `"not_official_statistics"` (the
  product carries none of the other three designations).

- issuer:

  Character or `NULL`. The body that conferred the designation, for
  example `"Office for Statistics Regulation"`. Default `NULL`.

- date:

  Date, character, or `NULL`. The date the designation was conferred or
  last reviewed. Default `NULL`.

## Value

An object of class `phs_accreditation`.

## See also

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
