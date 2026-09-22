# De-duplicate a character vector by appending -2, -3, etc.

Pure helper for unique anchor ID generation. Empty / whitespace inputs
are coerced to `"section"` so any caller can rely on every position
yielding a non-empty id.

## Usage

``` r
ensure_unique_ids(ids)
```

## Arguments

- ids:

  Character vector.

## Value

Character vector of the same length, with collisions resolved.
