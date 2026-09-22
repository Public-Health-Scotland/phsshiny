# Resolve a KPI pill's sentiment from direction and trend_val

Sentiment (`"good"` / `"bad"` / `"neutral"`) is a function of the
observed `direction` and the stable `trend_val` rule (the meaning of an
*increase*). Colour is therefore recomputed each render and never
encodes a fixed outcome that could go stale on a refresh.

## Usage

``` r
resolve_pill_sentiment(direction, trend_val)
```

## Arguments

- direction:

  Character. `"up"`, `"down"`, or `"neutral"`.

- trend_val:

  Character. `"positive"` (an increase is good), `"negative"` (an
  increase is bad), or `"neutral"` (no meaning).

## Value

Character: `"good"`, `"bad"`, or `"neutral"`.
