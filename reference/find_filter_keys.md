# Find filter keys in `session$userData` for a set of scopes

Single source of truth for "which filter keys are visible at this
point?". Used by
[`apply_page_filters()`](https://public-health-scotland.github.io/phsshiny/reference/apply_page_filters.md),
[`apply_component_filters()`](https://public-health-scotland.github.io/phsshiny/reference/apply_component_filters.md),
and
[`build_component_filter_caption()`](https://public-health-scotland.github.io/phsshiny/reference/build_component_filter_caption.md)
so they all see the same set of keys and don't disagree ordering, scope
rules, or deduplication.

Returns a named character vector mapping bare filter id -\> full
`session$userData` key. The mapping is deduplicated by id: if a filter
id appears in more than one scope (e.g. a page-scoped filter shadows a
global filter, or a component-scoped filter shadows the page filter of
the same name), the more-local scope wins.

Scope precedence (most-local first, which is also the precedence order
for shadowing): `component` -\> `page` -\> `global`.

Keys returned are also filtered to those that resolve to a callable
reactive - other `session$userData` entries (reactiveValues containers,
plain lists, ids vectors) that happen to share the prefix are silently
skipped, preventing `global_filter_descriptors` / `global_filter_rv`
false positives.

## Usage

``` r
find_filter_keys(
  session,
  scopes = c("global", "page", "component"),
  page_id = NULL,
  component_id = NULL
)
```

## Arguments

- session:

  Shiny session object.

- scopes:

  Character vector. Subset of `c("global", "page", "component")`. Order
  is irrelevant, precedence is fixed (component \> page \> global).

- page_id:

  Character or `NULL`. Required when `"page"` is in `scopes`.

- component_id:

  Character or `NULL`. Required when `"component"` is in `scopes`.

## Value

Named character vector: names are bare filter ids, values are the full
`session$userData` keys. Empty vector when nothing matches.
