# Locate a state file on disk

Resolves a state file's path with the precedence:

1.  Explicit `path` argument (when supplied, returned as-is).

2.  `getOption("phsshiny.<schema_name>_file")` override.

3.  Conventional `state_file_path(schema)`.

Returns the absolute path string when the file exists, or `NULL`
otherwise. Callers decide what to do with NULL (read returns an empty
list, write paths come from
[`state_file_path()`](https://public-health-scotland.github.io/phsshiny/reference/state_file_path.md)
directly so they can create the file).

## Usage

``` r
find_state_file(schema, path = NULL)
```

## Arguments

- schema:

  A `phs_state_schema`.

- path:

  Optional explicit path.

## Value

Character path or `NULL`.
