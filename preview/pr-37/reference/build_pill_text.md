# Build the text shown inside a KPI trend pill

Formats the magnitude of a change plus an optional comparison note. The
arrow icon (not a sign) carries direction, so the magnitude is always
rendered positive.

## Usage

``` r
build_pill_text(delta, format = "number", label = NULL, signed = FALSE)
```

## Arguments

- delta:

  Numeric scalar. The signed change.

- format:

  Character. The KPI value format (see
  [`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)).

- label:

  Character or `NULL`. Comparison note, e.g. "vs target".

- signed:

  Logical. When `TRUE`, prefix the magnitude with its sign (used for
  neutral pills, which show no arrow so the sign carries direction).
  When `FALSE`, the accompanying arrow carries direction.

## Value

Character. e.g. `"3.8 pts vs target"` or `"+400 vs plan"`.
