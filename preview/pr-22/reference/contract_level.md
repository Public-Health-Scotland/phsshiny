# Resolve how strictly a contract mismatch is treated

Resolves the contract level in this order: the option
`phsshiny.contract_level` (an explicit override for the current
session), then the configuration key `data.contract_level`, then the
default `"report"`. An unrecognised value is refused rather than
silently treated as the default, since a level nobody recognises
becoming the default without saying so is the failure mode this function
exists to prevent.

## Usage

``` r
contract_level(config = NULL)
```

## Arguments

- config:

  List or `NULL`. Configuration to read `data.contract_level` from,
  forwarded to
  [`phs_config_get()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config_get.md).
  Default `NULL`, meaning the currently loaded configuration.

## Value

Either `"report"` or `"block"`.
