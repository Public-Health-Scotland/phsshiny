# Warn when a large table renders client-side (in development)

Client-side rendering serialises every row into the page payload. For
typical publication tables that is fine, for very large tables it is
worth pre-aggregating or review side-side options. This emits a
dev-mode-only diagnostic above `threshold` rows.

## Usage

``` r
warn_large_client_table(data, threshold = 5000L)
```

## Arguments

- data:

  A data frame (silently ignored if not).

- threshold:

  Integer row count above which to warn.
