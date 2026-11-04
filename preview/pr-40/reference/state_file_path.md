# Conventional path for a state file

Returns `<getwd()>/meta/<schema$filename>`. The path is returned
regardless of whether the file or directory exists. Callers are
responsible for creating it on write or returning empty on read.

## Usage

``` r
state_file_path(schema)
```

## Arguments

- schema:

  A `phs_state_schema`.

## Value

Character. The conventional path.
