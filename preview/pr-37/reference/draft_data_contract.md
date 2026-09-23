# Draft a contract from a dataset that already exists

Writes a starting-point contract file (see
[`data_contracts`](https://code.publichealthscotland.scot/phsshiny/reference/data_contracts.md))
for a dataset that already exists, so that describing a data product
does not mean writing every column by hand. Each column's type, and
whether it allows a missing value, is read straight from the data. A
grain (the column or columns that together identify one row) is proposed
by looking for the smallest set of columns with no duplicate combination
of values, up to a bound described in the "Proposing a grain" section
below. That proposal is written as a real answer, not left blank, since
it is often right and an author starting from a guess that needs
checking has less work than one starting from nothing. It carries a
comment above it saying it was inferred rather than confirmed, so it
gets checked against what one row of the product actually represents
rather than trusted outright.

Two answers cannot be worked out from the data on its own, and are left
blank in the written file, each under a comment explaining what it is
for and what a valid answer looks like: the finest geography the product
may be shown at, and whether disclosure control has been applied.
Guessing either would look answered without having been checked by
anyone, which is worse than leaving it visibly blank.

A column that has rows, every one of them missing, is left blank the
same way. R still has to store such a column as something, most often
logical, but that choice is an artefact of every value being missing,
not a fact about what the column is meant to hold, so it is not written
as a type. A column with no rows at all is not this case. Nothing was
inferred from values it does not have. Its storage type was declared
when the column was created, so that declared type is written as normal.
[`read_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
refuses a file with any of the three answers above still blank, naming
which one is missing, so a draft cannot be used as a real contract until
a person has filled them in.

## Usage

``` r
draft_data_contract(data, path, name = NULL)
```

## Arguments

- data:

  A data frame to draft a contract from.

- path:

  Character. Where to write the draft file, for example
  `"admissions.contract.yml"`.

- name:

  Character or `NULL`. The name of the data product. When `NULL` (the
  default), a name is derived from `path`. Its directory and file
  extensions are dropped, and underscores and hyphens become spaces.

## Value

`path`, invisibly.

## Proposing a grain

A dataset with duplicate rows (two rows identical in every column) has
no grain, because no set of columns, however large, could tell those
rows apart. A dataset with no rows at all is written the same way, since
there is no row for any set of columns to identify. Both cases are
written as `"not_applicable"` directly, with no search.

Otherwise every column together is already known to identify each row,
since there are no duplicate rows. Combinations of one, two, and then
three columns are checked in turn, stopping at the first combination
with no duplicates, so the smallest working set is proposed rather than
the largest. That search is only attempted for a dataset with 12 columns
or fewer, so a wide table never turns this into a search across
thousands of combinations. Beyond that width, single columns are still
checked on their own, and if none identifies a row alone, every column
together is proposed instead, which is already known to work.

## See also

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
