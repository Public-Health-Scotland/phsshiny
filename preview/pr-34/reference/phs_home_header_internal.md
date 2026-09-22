# Render the home-page header

Full publication-mode header for the home page. Slots:

- **eyebrow**: free-text `metadata$publication_info`.

- **display H1**: `title`.

- **badge**: subtype-driven (OSR badge / pill). Right and centred
  aligned against the H1.

- **lede**: `subtitle`.

- **meta-strip**: publication date / period covered / next update in a
  labelled row separated by hairlines. Sourced from
  `context$current_data_release` (resolved from
  `meta/phs-data-history.yml`) when present, falling back to
  `meta$publication_date` / `period_covered` / `next_update` per field.
  See `build_header_meta_strip`.

## Usage

``` r
phs_home_header_internal(context)
```

## Arguments

- context:

  Build context list. Reads: `app_title`, `app_subtitle`, `app_meta`
  (with `publication_info`, `publication_date`, etc.),
  `publication_subtype`, `current_data_release`.

## Value

An `htmltools` `<header>` tag.
