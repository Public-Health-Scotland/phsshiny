# Build the `session$userData` key for a filter

All filter values are stored on `session$userData` under a key of the
form `<prefix><id>`. The prefix encodes the scope:

- Page-scoped filters: `"<page_id>_filter_"`

- Component-scoped filters: `"<component_id>_filter_"`

- Global filters: `"global_filter_"`

The control panel materialiser sets `context$filter_prefix` to the
resolved prefix so descendant filter materialisers don't have to
recompute it. When that context is missing (legacy callers, isolated
tests) we fall back to `<page_id>_filter_`, defaulting to
`global_filter_` if no `page_id` is set either.

Centralising the format here means a future scope change (e.g. a new
`section_filter_` prefix) only edits one site.

## Usage

``` r
make_filter_key(id, context)
```

## Arguments

- id:

  Character. The filter id (without prefix).

- context:

  Materialise context list. Read keys: `filter_prefix`, `page_id`.

## Value

Character. The full `session$userData` key.
