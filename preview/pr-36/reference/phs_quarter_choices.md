# Quarter choices

Creates a named character vector of calendar or financial-year quarter
options.

## Usage

``` r
phs_quarter_choices(from, to = NULL, financial = FALSE, reverse = FALSE)
```

## Arguments

- from:

  Character or Date. Start quarter (`"2020-Q1"` or `"2020-01"`).

- to:

  Character or Date. End quarter. Defaults to the current quarter.

- financial:

  Logical. `TRUE` for financial-year quarters (Q1 = Apr-Jun).

- reverse:

  Logical. If `TRUE`, most recent quarter first.

## Value

A named character vector for `phs_input_select(choices=)`.

## See also

Other choices:
[`phs_month_year_choices()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_month_year_choices.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_select("Quarter", choices = phs_quarter_choices("2023-Q1", "2024-Q4"))
phs_input_select("Financial Quarter",
  choices = phs_quarter_choices("2023-Q1", "2024-Q4", financial = TRUE)
)
} # }
```
