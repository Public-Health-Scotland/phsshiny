# Data contracts

A contract describes a data product without holding any of its data. It
states what the columns are, what one row of the data represents (its
grain), the finest geography (the smallest area, such as a health board
or a data zone) the product may be shown at, and whether disclosure
control (adjusting or withholding values so no individual can be
identified from published figures) has been applied. Because a contract
holds no data, it can be written where the data is produced and read
wherever the data is used, before either side has seen the actual
dataset.

## The constructors

- [`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md) -
  the contract itself, a name, its columns, its grain, its geography
  level, and its disclosure control statement.

- [`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md) -
  one column, its type, whether a missing value is allowed, and an
  optional description.

- [`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md) -
  the disclosure control statement carried by a contract.

- [`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md) -
  one source that contributed to the product, recorded as a code and the
  register it belongs to.

- [`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md) -
  the official statistics designation a product carries, and who
  conferred it.

- [`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md) -
  an optional descriptive record for the product. Most of its field
  names follow established data-catalogue standards, and a further
  eleven describe quality concepts drawn from the Public Health Scotland
  open data standards, named here in this package's own words.
