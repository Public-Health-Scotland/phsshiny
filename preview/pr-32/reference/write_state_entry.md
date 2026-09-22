# Write a new entry to a state file

Reads the existing file (if any), validates the new entry, refuses
duplicate entry-keys, appends, and writes atomically (tempfile +
rename). Returns the post-write entry list invisibly so callers can
confirm what has persisted.

## Usage

``` r
write_state_entry(schema, entry, path = NULL)
```

## Arguments

- schema:

  A `phs_state_schema`.

- entry:

  Named list. Must contain all `schema$required_fields`.

- path:

  Optional explicit path. When NULL and no file exists, creates one at
  `file.path(getwd(), schema$filename)`.

## Value

Invisible list of entries (sorted, newest first).
