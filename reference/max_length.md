# Maximum length rule

Maximum length rule

## Usage

``` r
max_length(value, message = NULL)
```

## Arguments

- value:

  Integer. Maximum character count.

- message:

  Character or `NULL`. Custom error message.

## Value

A validation rule list.

## See also

Other form-rules:
[`custom()`](https://public-health-scotland.github.io/phsshiny/reference/custom.md),
[`email()`](https://public-health-scotland.github.io/phsshiny/reference/email.md),
[`max_value()`](https://public-health-scotland.github.io/phsshiny/reference/max_value.md),
[`min_length()`](https://public-health-scotland.github.io/phsshiny/reference/min_length.md),
[`min_value()`](https://public-health-scotland.github.io/phsshiny/reference/min_value.md),
[`pattern()`](https://public-health-scotland.github.io/phsshiny/reference/pattern.md),
[`required()`](https://public-health-scotland.github.io/phsshiny/reference/required.md),
[`url_rule()`](https://public-health-scotland.github.io/phsshiny/reference/url_rule.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_text("Title", rules = list(max_length(100)))
} # }
```
