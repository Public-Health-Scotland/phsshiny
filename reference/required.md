# Required field rule

Creates a validation rule that requires a non-empty value.

## Usage

``` r
required(message = NULL, when = NULL)
```

## Arguments

- message:

  Character or `NULL`. Custom error message. Default:
  `"This field is required"`.

- when:

  Function or `NULL`. Conditional function receiving `all_values` (named
  list of all form field values). If provided, the rule only applies
  when the function returns `TRUE`. Default: `NULL` (always applies).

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
[`url_rule()`](https://public-health-scotland.github.io/phsshiny/reference/url_rule.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_text("name", "Name", rules = list(required()))

# Conditional: only required when type is "external"
phs_input_text("url", "URL", rules = list(
  required(when = function(all_values) all_values$type == "external")
))
} # }
```
