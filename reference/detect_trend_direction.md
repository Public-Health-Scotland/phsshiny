# Detect trend direction from a trend string

Analyses a trend string (e.g., `"+2.1%"`, `"-0.5"`) and returns the
direction. Strings starting with `+` or a digit are `"up"`, strings
starting with `-` are `"down"`, and anything else is `"neutral"`.

## Usage

``` r
detect_trend_direction(trend)
```

## Arguments

- trend:

  Character or `NULL`. The trend string to analyse.

## Value

Character: `"up"`, `"down"`, or `"neutral"`.
