# Assert a condition with custom error message

Assert a condition with custom error message

## Usage

``` r
assert_that(condition, message)
```

## Arguments

- condition:

  Logical. Condition that must be TRUE.

- message:

  Character string. Error message if condition is FALSE.

## Value

NULL invisibly if condition is TRUE, throws an error otherwise.

## Examples

``` r
if (FALSE) { # \dontrun{
assert_that(length(x) > 0, "Input must not be empty")
assert_that(inherits(x, "data.frame"), "Input must be a data frame")
} # }
```
