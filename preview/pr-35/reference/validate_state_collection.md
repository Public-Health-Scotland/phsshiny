# Validate a parsed state-collection against its schema

Hard-fails on:

- Missing or unsupported `schema_version`.

- Missing collection key.

- Any entry missing a required field.

Returns the validated, normalised list of entries (collection contents
only - top-level wrapping is stripped). Each entry is a plain named list
with required fields populated and optional fields carried through.

## Usage

``` r
validate_state_collection(schema, parsed)
```

## Arguments

- schema:

  A `phs_state_schema`.

- parsed:

  Output of `parse_state_yaml`.

## Value

List of entry lists.
