# Register / look up / clear a state-file schema

`register_state_schema()` is idempotent - re-registering an existing
name overwrites it. Tests use `unregister_state_schema()` to clean up
after themselves, and production code never calls it.

## Usage

``` r
register_state_schema(schema)

get_state_schema(name)

unregister_state_schema(name)
```

## Arguments

- schema:

  A `phs_state_schema` (for register).

- name:

  Character (for get / unregister).
