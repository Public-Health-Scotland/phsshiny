# Aggregate a single column with a named aggregation

Aggregate a single column with a named aggregation

## Usage

``` r
aggregate_column(df, column, calc)
```

## Arguments

- df:

  Data frame or `NULL`.

- column:

  Character. Column name.

- calc:

  Character. One of sum/mean/median/count/max/min.

## Value

Numeric scalar, or `NA_real_` on any failure.
