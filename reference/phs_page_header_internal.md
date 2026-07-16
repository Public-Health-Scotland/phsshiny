# Render a content-page header

Compact per-page header for non-home pages. The navbar shows only the
PHS logo, so the app title is reinforced as a small "eyebrow" line above
each page's H1. The publication subtype badge (OSR badge, pill) is
right-aligned alongside the \[eyebrow + H1 + optional subtitle\] text
block.

## Usage

``` r
phs_page_header_internal(context, page)
```

## Arguments

- context:

  Build context list.

- page:

  The `phs_page` descriptor being materialised.

## Details

Slots:

- **eyebrow**: `context$app_title`.

- **H1**: `page$title` at the compact h1 size - owns the page's heading;
  the page emits no other H1.

- **subtitle**: optional `page$subtitle` for short extra context below
  the H1 (e.g. "Quarterly admissions view").

- **badge**: subtype-driven (OSR badge / pill). Hidden when no subtype
  and no free-text `publication_type`.
