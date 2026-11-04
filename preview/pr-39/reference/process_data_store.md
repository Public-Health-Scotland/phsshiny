# The process-wide data store

One store per R process, created on first use and sized from
`data.process_cache_mb`, so a worker that serves many sessions holds one
copy of each dataset and cannot grow without bound.

## Usage

``` r
process_data_store()
```

## Value

A `cachem` memory cache.
