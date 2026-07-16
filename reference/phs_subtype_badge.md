# Render the publication-subtype badge

Dispatches on `metadata$publication_subtype` (set by the subtype
wrappers `phs_accredited_official_stats`, `phs_official_stats`,
`phs_official_stats_in_dev`). Falls back to a generic text pill when no
subtype is set but a free-text `publication_type` is supplied via
[`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md).

## Usage

``` r
phs_subtype_badge(subtype, publication_type = NULL)
```

## Arguments

- subtype:

  Character or NULL. The machine-readable subtype slug.

- publication_type:

  Character or NULL. Display label.

## Value

An `htmltools` tag, or NULL.
