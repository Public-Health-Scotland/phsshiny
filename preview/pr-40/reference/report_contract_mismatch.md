# Act on the result of checking data against its contract

Runs
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md)
and then decides what to do with what it finds.

At the `"report"` level, a mismatch is told to the developer through
[`dev_inform()`](https://code.publichealthscotland.scot/phsshiny/reference/dev_inform.md)
and the findings are returned so a page can disclose them. Nothing
stops. At the `"block"` level, a mismatch raises an error listing what
did not match and naming the dataset it came from. Data that matches its
contract returns an empty list at either level.

## Usage

``` r
report_contract_mismatch(data, contract, source_label, level)
```

## Arguments

- data:

  A data frame to check.

- contract:

  A
  [`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
  object.

- source_label:

  Character. A name for `data`, used in the developer diagnostic and in
  the error raised at the `"block"` level, so the message says which
  dataset the mismatch came from.

- level:

  Character. Either `"report"` or `"block"`. See
  [`contract_level()`](https://code.publichealthscotland.scot/phsshiny/reference/contract_level.md).

## Value

The list of findings from
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
possibly empty.
