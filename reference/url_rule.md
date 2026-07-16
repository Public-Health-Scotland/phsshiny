# URL format rule

URL format rule

## Usage

``` r
url_rule(message = NULL)
```

## Arguments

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
[`pattern()`](https://public-health-scotland.github.io/phsshiny/reference/pattern.md),
[`required()`](https://public-health-scotland.github.io/phsshiny/reference/required.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_text("Website", rules = list(url_rule()))
} # }
```
