# Compare two versions of a contract

Compares an earlier
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
against a later one and reports every place the two describe the product
differently. Each change carries a short code naming what kind of change
it is, the column it is about (when it is about a column at all), and a
severity, so a caller can render the list for a person to read or filter
it down to only the changes that matter for a particular purpose.

A column that has been renamed is reported as one column removed and one
column added, never as a rename. Nothing in either contract says that
the column that vanished and the column that appeared are the same one
under a new name, and guessing that they are would be exactly the kind
of assumption this comparison is meant to avoid making.

## Usage

``` r
compare_data_contracts(old, new)
```

## Arguments

- old, new:

  [`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
  objects. `old` is the earlier version of the contract, `new` is the
  version it is compared against.

## Value

A list of changes, empty when `old` and `new` describe the product
identically. Each change is a list with three elements:

- `change` - a short code naming the kind of change: `column_removed`,
  `column_added`, `column_type_changed`, `column_required_changed`,
  `column_description_changed`, `column_null_changed`,
  `column_lookup_changed`, `column_order_changed`, `grain_changed`,
  `lowest_geography_changed`, `disclosure_control_changed`,
  `accreditation_changed`, `conforms_to_changed`, `legal_basis_changed`,
  or `name_changed`.

- `column` - the name of the column the change is about, or `NA` when
  the change is not about a column at all (a change to the grain, the
  geography, the disclosure control statement, the accreditation, or the
  order columns are listed in).

- `severity` - `"breaking"` when a consumer relying on the old contract
  could be affected by the change, or `"informational"` when the change
  is worth knowing about but nothing a consumer relied on could have
  broken.

## How severity is decided

Removing a column, changing its type, or making a column that used to
allow a missing value refuse one, are all `"breaking"`. Existing code
reading the old contract could rely on exactly the thing that changed.
The same is true of a column's `null` markers (the strings that count as
a missing value) changing at all, in either direction, since the same
data file is then read as missing in different places by the two
contracts. Adding a column, relaxing a column that used to refuse a
missing value to now allow one, and changing a column's description, are
`"informational"`. Nothing that worked under the old contract stops
working under the new one.

A changed grain (the column or columns that together identify one row)
is always `"breaking"`, since anything counting or joining on the old
grain is now counting or joining on the wrong thing. Reordering the
columns, with the set of columns otherwise unchanged, is also always
`"breaking"`. The sidecar file a contract can produce for the tabular
metadata standard (see
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md))
matches a data file's columns to a schema's columns by position, so a
reordered contract describes the data file wrongly even though every
column it names is still there.

A column's `lookup` (the fixed set of values it is allowed to hold)
losing a value is `"breaking"`, since a value a consumer expected to see
can no longer appear, and gaining one is `"informational"`. The two can
both be true at once, for example when one value is replaced by another,
and are then both reported.

A changed `lowest_geography` (the finest geography the product may be
shown at) is `"breaking"` when the product may now be shown at a finer
geography than before, since that is more detail than a consumer built
against the old contract was expecting, and `"informational"` when it
moves to a coarser geography. Deciding which direction a change moved
needs an order over geography levels, held in `.geography_levels` in
this file, running from the whole of Scotland down to the smallest area
routinely published. A `lowest_geography` value that is not one of those
levels is treated as unknown rather than guessed at, and a change
involving it is always reported as `"informational"`, since there is
then no way to tell which direction it moved.

A changed `disclosure_control` statement (whether disclosure control has
been applied, and how) is always `"breaking"`, since what a reader may
do with the figures rests on that statement. A changed `accreditation`
(see
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md))
is judged by what a reader of the old contract could have relied on, not
by a fixed tier among the designations the regulator sets out. Moving to
a stronger claim, such as gaining independent review, leaving a
developmental state, or gaining a designation where there was none, is
`"informational"`. Moving to a weaker claim, or to no designation at
all, is `"breaking"`, since a specific claim the old contract made no
longer holds.

A changed `conforms_to` (the standard or code of practice the product
claims to follow) or `legal_basis` (the power the product is produced
under) is always `"breaking"`, in either direction, gaining, losing or
swapping the value, since a reader of the old contract relied on a
specific claim that no longer holds. A changed `name` is
`"informational"`, since it is a label rather than a claim about the
data.

## See also

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
