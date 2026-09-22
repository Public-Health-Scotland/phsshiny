# Read a state file end-to-end

Composes `find_state_file` + `parse_state_yaml` +
`validate_state_collection` + `sort_state_collection`. Returns an empty
list when the file is absent (consumers decide whether absence is an
error). Hard-errors on malformed content.

## Usage

``` r
read_state_file(schema, path = NULL)
```

## Arguments

- schema:

  A `phs_state_schema`.

- path:

  Optional explicit path.

## Value

List of entries (newest first by default).
