# Pattern match rule

Pattern match rule

## Usage

``` r
pattern(regex, message = NULL)
```

## Arguments

- regex:

  Character. Regular expression to match against.

- message:

  Character or `NULL`. Custom error message.

## Value

A validation rule list.

## See also

Other form-rules:
[`custom()`](https://code.publichealthscotland.scot/phsshiny/reference/custom.md),
[`email()`](https://code.publichealthscotland.scot/phsshiny/reference/email.md),
[`max_length()`](https://code.publichealthscotland.scot/phsshiny/reference/max_length.md),
[`max_value()`](https://code.publichealthscotland.scot/phsshiny/reference/max_value.md),
[`min_length()`](https://code.publichealthscotland.scot/phsshiny/reference/min_length.md),
[`min_value()`](https://code.publichealthscotland.scot/phsshiny/reference/min_value.md),
[`required()`](https://code.publichealthscotland.scot/phsshiny/reference/required.md),
[`url_rule()`](https://code.publichealthscotland.scot/phsshiny/reference/url_rule.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_text("Postcode", rules = list(pattern("^[A-Z]{1,2}[0-9]")))
} # }
```
