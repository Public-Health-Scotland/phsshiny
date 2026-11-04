# Check a declaration's rows against its contract

Runs the contract check and applies the policy the configuration asks
for. At the `report` level the developer is told through
[`dev_inform()`](https://code.publichealthscotland.scot/phsshiny/reference/dev_inform.md)
and the application carries on, at the `block` level it stops with the
dataset named. A reader is told nothing at either level, because a
mismatch is a question for the people who build and deploy the
application rather than for the person reading it.

## Usage

``` r
check_declared_data(data, declaration, config = NULL)
```

## Arguments

- data:

  A data frame, the rows that were read.

- declaration:

  The `phs_data` object they were read for.

- config:

  List or `NULL`. Forwarded to
  [`contract_level()`](https://code.publichealthscotland.scot/phsshiny/reference/contract_level.md).

## Value

The findings, invisibly. Empty when the data matches or the declaration
carries no contract.
