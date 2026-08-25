# Maximum value rule

Maximum value rule

## Usage

``` r
max_value(value, message = NULL)
```

## Arguments

- value:

  Numeric. Maximum allowed value.

- message:

  Character or `NULL`. Custom error message.

## Value

A validation rule list.

## See also

Other form-rules:
[`custom()`](https://code.publichealthscotland.scot/phsshiny/reference/custom.md),
[`email()`](https://code.publichealthscotland.scot/phsshiny/reference/email.md),
[`max_length()`](https://code.publichealthscotland.scot/phsshiny/reference/max_length.md),
[`min_length()`](https://code.publichealthscotland.scot/phsshiny/reference/min_length.md),
[`min_value()`](https://code.publichealthscotland.scot/phsshiny/reference/min_value.md),
[`pattern()`](https://code.publichealthscotland.scot/phsshiny/reference/pattern.md),
[`required()`](https://code.publichealthscotland.scot/phsshiny/reference/required.md),
[`url_rule()`](https://code.publichealthscotland.scot/phsshiny/reference/url_rule.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_number("Age", rules = list(max_value(120)))
} # }
```
