# Find filter keys in `session$userData` for a set of scopes

Single source of truth for "which filter keys are visible at this
point?". Used by
[`apply_page_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_page_filters.md)
and
[`apply_component_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_component_filters.md)
so they both see the same set of keys and don't disagree on ordering,
scope rules, or deduplication.

Returns a named character vector mapping bare filter id -\> full
`session$userData` key. The mapping is deduplicated by id: if a filter
id appears in more than one scope (e.g. a page-scoped filter shadows a
global filter, or a component-scoped filter shadows the page filter of
the same name), the more-local scope wins.

Scope precedence (most-local first, which is also the precedence order
for shadowing): `component` -\> `page` -\> `global`.

Keys come from the per-session filter registry (see
[`record_filter_key()`](https://code.publichealthscotland.scot/phsshiny/reference/record_filter_key.md)),
not from scanning `session$userData` for a prefix. Sibling entries such
as `global_filter_descriptors` are never candidates, and a page with id
`"global"` keeps its own page scope rather than merging with the
app-level one.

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
