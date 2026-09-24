# Describe a data product using the Public Health Scotland metadata fields

An optional descriptive record for a data product, carried by
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md).
Only accepts the field names below, so the same words are used in the
app, in the data catalogue, and in the written contract.

`title`, `description`, `identifier`, `landing_page`, `contact`,
`licence`, `version` and `created` are the general fields any data
catalogue uses to describe a dataset. They follow the Dublin Core
Metadata Terms
(<https://www.dublincore.org/specifications/dublin-core/dcmi-terms/>)
and the W3C Data Catalog Vocabulary
(<https://www.w3.org/TR/vocab-dcat/>), though not always under the
identical name. `contact` matches the Data Catalog Vocabulary's
`contactPoint`, and `licence` matches the Dublin Core term `license`,
spelled here the way Public Health Scotland spells it.

The other eleven fields are quality statements specific to Public Health
Scotland's own publications. The concepts they cover are drawn from
section 5, "Metadata", of the Open Data Standards for Public Health
Scotland and the Scottish Health and Social Care Open Data Platform,
version 1.0, 23 August 2021
(<https://www.opendata.nhs.scot/uploads/admin/PHS-Open-Data-Standards-Version-1.0.pdf>).
That section is a plain-English table of labels, such as "Frequency" and
"Continuity of data", with no field names of its own, so the eleven
names used here are this package's own choice rather than a name the
standard itself defines. Two of the eleven also match an established
general term. `frequency` corresponds to `dcterms:accrualPeriodicity`
and `coverage` to `dcterms:coverage`. The other nine are statistical
quality concepts with no equivalent term in schema.org, Dublin Core or
DCAT. Where a row's own label is long, such as "Time frame of data and
timeliness" or "Relevance and key uses of the statistics", the name
chosen here keeps only its core word rather than reproducing the label
in full.

## Usage

``` r
phs_data_metadata(...)
```

## Arguments

- ...:

  Named fields. Every name must be one of `title` (a short, descriptive
  title for the product), `description` (a longer explanation of what
  the product covers), `identifier` (a stable code identifying the
  product), `landing_page` (a web address with more information about
  the product), `contact` (how to reach whoever maintains the product),
  `licence` (the terms the product is released under), `version` (the
  version of this descriptive record), `created` (the date the product
  was first published), `sources` (a list of
  [`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md)
  objects, the sources that contributed to the product), and the quality
  statements `frequency` (how often the product is released), `coverage`
  (the spatial or time period the product covers), `timeliness` (the gap
  between the data being collected and published), `completeness`
  (limitations affecting how complete the product is), `accuracy`
  (limitations affecting how accurate the product is), `continuity`
  (changes that affect comparing the product over time), `concepts`
  (terms and definitions a reader needs to interpret the product),
  `disclosure` (the disclosure control methods applied),
  `revision_statement` (whether and how the product is revised after
  first publication), `statistics_designation` (the product's official
  statistics status in plain words), and `relevance` (what the product
  is used for). None are required, supply only the fields that apply to
  this product.

## Value

An object of class `phs_data_metadata`.

## See also

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
