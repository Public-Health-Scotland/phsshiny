# Describe the disclosure control applied to a data product

States whether disclosure control (adjusting or withholding values so no
individual can be identified from published figures) has been applied to
a data product. Carried by
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
where it is a required argument, so that a product with no stated answer
is visibly missing one rather than silently assumed to be safe.

This records what was done to these particular figures. The
organisation's disclosure control policy, the rule that decides when
control is needed and how it is carried out, is the same across every
product and belongs in configuration rather than here. Repeating that
policy on each contract is how several slightly different statements of
the same rule come about.

## Usage

``` r
phs_disclosure_control(status, method = NULL, date = NULL)
```

## Arguments

- status:

  Character. One of `"applied"` (disclosure control has been applied),
  `"not_required"` (the data does not need disclosure control, for
  example because it holds no small counts), or `"not_applicable"` (the
  product is not the kind of output disclosure control would apply to).

- method:

  Character or `NULL`. How disclosure control was applied, for example
  `"rounding to 5"` or `"suppression"`. Required when `status` is
  `"applied"`, because a claim that disclosure control was applied
  cannot be checked by anyone reading the contract unless it also says
  how. Default `NULL`.

- date:

  Date, character, or `NULL`. The date disclosure control was applied or
  reviewed. Default `NULL`.

## Value

An object of class `phs_disclosure_control`.

## See also

Other contracts:
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md),
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md),
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md),
[`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md),
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md),
[`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md),
[`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md),
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md),
[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
