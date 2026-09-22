# Drop the process-wide data store

Clears the store so the next read builds a fresh one. Used by tests that
need a known-empty store.

## Usage

``` r
reset_process_data_store()
```

## Value

`NULL`, invisibly.
