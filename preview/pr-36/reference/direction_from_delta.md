# Classify a numeric change into a trend direction

Maps the sign of a delta (value minus baseline) to a direction. `tol`
lets near-zero changes read as flat.

## Usage

``` r
direction_from_delta(delta, tol = 0)
```

## Arguments

- delta:

  Numeric scalar, or `NULL`.

- tol:

  Numeric. Absolute changes within `tol` are `"neutral"`.

## Value

Character: `"up"`, `"down"`, or `"neutral"`.
