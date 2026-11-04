# Group filter outcomes by scope

Scopes are listed in the order filters apply, global first. Scopes that
share a label (global and page on a one-page app) become one group.

## Usage

``` r
caption_scope_groups(outcomes, desc_map, scope_labels)
```

## Arguments

- outcomes:

  Outcome list from
  [`apply_filter_set()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_filter_set.md).

- desc_map:

  Named descriptor list from
  [`build_filter_descriptor_map()`](https://code.publichealthscotland.scot/phsshiny/reference/build_filter_descriptor_map.md).

- scope_labels:

  Named vector from
  [`caption_scope_labels()`](https://code.publichealthscotland.scot/phsshiny/reference/caption_scope_labels.md).

## Value

A list of `list(label, active, not_applied, not_applied_kind)`.
`not_applied_kind` holds `"skipped"` or `"failed"` for each entry of
`not_applied`, at the same index. Groups with nothing to say are
dropped.
