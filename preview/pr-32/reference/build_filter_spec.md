# Build a filter spec from a filter descriptor and input value

Internal helper that converts a filter descriptor and its current input
value into an \`apply\`-ready spec, or returns \`NULL\` when the filter
is not restricting rows.

## Usage

``` r
build_filter_spec(filter, val)
```

## Arguments

- filter:

  A filter descriptor (e.g., \`phs_filter_select\`).

- val:

  The current input value for the filter.

## Value

A list with keys \`id\`, \`column\`, \`operator\`, and \`value\` (and
\`filter_func\` for custom filters), or \`NULL\` if the filter is not
active.
