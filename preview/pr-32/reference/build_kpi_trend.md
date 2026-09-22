# Resolve a KPI trend (direction, sentiment, pill text)

One mechanism for both trend modes. When `trend` is a string it is shown
verbatim, with the arrow taken from an explicit leading sign. When
`trend` is a number it is a baseline, and the change from `value` is
computed. Returns `NULL` when there is nothing to show (no trend, or a
non-finite value), which the renderer treats as "draw no pill".

## Usage

``` r
build_kpi_trend(
  value_num,
  trend,
  trend_label = NULL,
  trend_val = "neutral",
  format = "number"
)
```

## Arguments

- value_num:

  Numeric scalar or `NULL`. The KPI's hero value.

- trend:

  Number, character string, or `NULL`. See
  [`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md).

- trend_label:

  Character or `NULL`. Comparison note for a numeric trend.

- trend_val, format:

  See
  [`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md).

## Value

`list(direction, sentiment, text)` or `NULL`.
