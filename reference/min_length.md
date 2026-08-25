# Minimum length rule

Minimum length rule

## Usage

``` r
min_length(value, message = NULL)
```

## Arguments

- value:

  Integer. Minimum character count.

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
[`min_value()`](https://code.publichealthscotland.scot/phsshiny/reference/min_value.md),
[`pattern()`](https://code.publichealthscotland.scot/phsshiny/reference/pattern.md),
[`required()`](https://code.publichealthscotland.scot/phsshiny/reference/required.md),
[`url_rule()`](https://code.publichealthscotland.scot/phsshiny/reference/url_rule.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_text("Title", rules = list(min_length(3)))
} # }
```
