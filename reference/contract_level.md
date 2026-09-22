# Resolve how strictly a contract mismatch is treated

Resolves the contract level from the option `phsshiny.contract_level`
(an explicit override for the current session), and failing that from
the configuration key `data.contract_level`, which the package's own
configuration file always defines. An unrecognised value is refused
rather than silently treated as the default, since a level nobody
recognises becoming the default without saying so is the failure mode
this function exists to prevent.

## Usage

``` r
contract_level(config = NULL)
```

## Arguments

- config:

  List or `NULL`. Configuration to read `data.contract_level` from,
  forwarded to
  [`phs_config_get()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config_get.md).
  Default `NULL`, meaning the configuration currently in force. A
  configuration passed here has to define the key.

## Value

Either `"report"` or `"block"`.
