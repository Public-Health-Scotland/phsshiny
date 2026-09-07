# Construct a state-file schema

Construct a state-file schema

## Usage

``` r
new_state_schema(
  name,
  filename,
  collection_key,
  entry_key,
  required_fields,
  optional_fields = character(),
  order_by = NULL,
  order_dir = c("desc", "asc"),
  schema_version = 1L
)
```

## Arguments

- name:

  Character. Internal schema name (e.g. `"app_history"`).

- filename:

  Character. The YAML filename consumers create at the project root
  (e.g. `"phs-app-history.yml"`).

- collection_key:

  Character. The top-level YAML key under which entries live (e.g.
  `"releases"`).

- entry_key:

  Character. The entry-level field that uniquely identifies an entry
  within the collection (e.g. `"version"`). Used for de-duplication and
  ordering.

- required_fields:

  Character vector. Fields each entry must supply. `entry_key` is
  auto-included.

- optional_fields:

  Character vector. Fields entries MAY supply.

- order_by:

  Character or `NULL`. Field to sort entries by. Defaults to
  `entry_key`. Set to a different field when the identity field doesn't
  sort meaningfully (e.g. version strings -\> sort by `date` instead).

- order_dir:

  One of `"desc"` (default, newest first) or `"asc"`.

- schema_version:

  Integer. The on-disk `schema_version` value this schema understands.
  Files with a different version trigger a hard error directing
  consumers at the documented migration path.

## Value

An object of class `phs_state_schema`.
