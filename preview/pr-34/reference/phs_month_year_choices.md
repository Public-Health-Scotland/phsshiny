# Month-year choices

Creates a named character vector of month-year options. Labels are
human-readable (e.g., `"January 2024"`), and values are ISO-style
`"YYYY-MM"` strings.

## Usage

``` r
phs_month_year_choices(from, to = NULL, reverse = FALSE)
```

## Arguments

- from:

  Character or Date. Start month (`"2020-01"` or `"2020-01-01"`).

- to:

  Character or Date. End month. Defaults to the current month.

- reverse:

  Logical. If `TRUE`, most recent month first.

## Value

A named character vector for `phs_input_select(choices=)`.

## See also

Other choices:
[`phs_quarter_choices()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_quarter_choices.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_input_select("Month",
  choices = phs_month_year_choices("2023-01", "2024-12"),
  rules = list(required = TRUE)
)
} # }
```
