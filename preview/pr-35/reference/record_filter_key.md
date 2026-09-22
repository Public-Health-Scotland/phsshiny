# Record that a session key holds a filter's value reactive

Filter discovery: sibling keys such as `global_filter_descriptors` share
the prefix, and a page with id of `"global"` produces keys
indistinguishable from app-level ones. Registering each filter as it is
created makes a fixed and reliable system with no guessing.

Called by every materialiser that writes a filter reactive, immediately
after the assignment.

## Usage

``` r
record_filter_key(session, key, id, context)
```

## Arguments

- session:

  Shiny session object.

- key:

  Character. The `session$userData` key holding the reactive.

- id:

  Character. The filter's bare id.

- context:

  The materialise context (used to derive scope and owner).

## Value

Invisibly `key`.
