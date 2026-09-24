# Compare data against its contract

Compares a data frame against a
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
and reports every place the two disagree. The checks run in a fixed
order. First a column the contract names but the data does not have,
then a column the data has but the contract does not name (this is how a
contract's grain, the column or columns that together identify one row,
quietly changes without anyone updating the contract), then the two
sides naming the same columns but listing them in a different order
(this matters because the sidecar that
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md)
generates from a contract matches a data file's columns to its schema by
position rather than by name), then a column whose values are not the
type the contract states, a column marked `required` that holds a
missing value, and rows that share the same value in every column the
contract's grain names.

Every problem is reported, rather than stopping at the first one found,
so a pipeline author sees the whole picture in a single run. A pipeline
author who wants a mismatch to stop the run, rather than merely be
reported, reads the findings back and stops when there are any, as the
*Examples* section below shows.

## Usage

``` r
check_data_contract(data, contract)
```

## Arguments

- data:

  A data frame to check.

- contract:

  A
  [`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
  object to check `data` against.

## Value

A list of findings, empty when `data` matches `contract`. Each finding
is a list with three elements: `column` (the column, or columns, the
finding is about), `problem` (a short code identifying the kind of
mismatch), and `detail` (a sentence describing what was found).

## See also

Other contracts:
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)

## Examples

``` r
contract <- phs_data_contract(
  name = "Admissions",
  columns = list(year = phs_data_column("integer", required = TRUE)),
  grain = "year",
  lowest_geography = "not_applicable",
  disclosure_control = phs_disclosure_control("not_required")
)
data <- data.frame(year = c(2023L, 2024L))

# A pipeline author stops the run when the data does not match its
# contract, rather than letting the mismatch reach a reader unnoticed.
findings <- check_data_contract(data, contract)
if (length(findings) > 0) {
  stop(
    sprintf(
      "data does not match its contract (%d problem(s)): %s",
      length(findings),
      paste(vapply(findings, function(f) f$detail, character(1)),
        collapse = "; "
      )
    ),
    call. = FALSE
  )
}
```
