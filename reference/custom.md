# Custom validation rule

Creates a validation rule with an arbitrary R function. The function
receives the field value and all form values, and should return `NULL`
(valid) or an error message string (invalid).

## Usage

``` r
custom(func)
```

## Arguments

- func:

  Function with signature `function(value, all_values)`. Must return
  `NULL` for valid input or a character string error message for invalid
  input.

## Value

A validation rule list.

## See also

Other form-rules:
[`email()`](https://public-health-scotland.github.io/phsshiny/reference/email.md),
[`max_length()`](https://public-health-scotland.github.io/phsshiny/reference/max_length.md),
[`max_value()`](https://public-health-scotland.github.io/phsshiny/reference/max_value.md),
[`min_length()`](https://public-health-scotland.github.io/phsshiny/reference/min_length.md),
[`min_value()`](https://public-health-scotland.github.io/phsshiny/reference/min_value.md),
[`pattern()`](https://public-health-scotland.github.io/phsshiny/reference/pattern.md),
[`required()`](https://public-health-scotland.github.io/phsshiny/reference/required.md),
[`url_rule()`](https://public-health-scotland.github.io/phsshiny/reference/url_rule.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_text("title", "Title", rules = list(
  custom(function(value, all_values) {
    if (nchar(value) > 0 && !grepl("^[A-Z]", value)) {
      "Must start with an uppercase letter"
    }
  })
))
} # }
```
