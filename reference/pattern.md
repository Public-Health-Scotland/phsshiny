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
[`custom()`](https://public-health-scotland.github.io/phsshiny/reference/custom.md),
[`email()`](https://public-health-scotland.github.io/phsshiny/reference/email.md),
[`max_length()`](https://public-health-scotland.github.io/phsshiny/reference/max_length.md),
[`max_value()`](https://public-health-scotland.github.io/phsshiny/reference/max_value.md),
[`min_length()`](https://public-health-scotland.github.io/phsshiny/reference/min_length.md),
[`min_value()`](https://public-health-scotland.github.io/phsshiny/reference/min_value.md),
[`required()`](https://public-health-scotland.github.io/phsshiny/reference/required.md),
[`url_rule()`](https://public-health-scotland.github.io/phsshiny/reference/url_rule.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_text("Postcode", rules = list(pattern("^[A-Z]{1,2}[0-9]")))
} # }
```
