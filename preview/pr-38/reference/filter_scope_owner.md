# Describe a filter's scope and owner from the materialise context

A filter belongs to exactly one scope, with page and component scopes
further owned by a specific page or component. Recording the owner is
what lets a page legitimately be called "global" without its filters
being mistaken for app-level ones.

## Usage

``` r
filter_scope_owner(context)
```

## Arguments

- context:

  The materialise context the filter was rendered with.

## Value

`list(scope, owner)`. `owner` is `NA` for the global scope, which has
only one owner by definition.
