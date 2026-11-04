# Build the page-level TOC sidebar

Collects top-level `phs_section` children from a `phs_page` descriptor,
generates stable, unique anchor IDs, and returns an `<aside>` containing
a `<nav>` of anchor links.

The returned object is a list with two components:

- `aside`:

  The `<aside>` tag, or `NULL` if the page has no titled top-level
  sections.

- `section_ids`:

  Named character vector mapping each section's positional index (`"1"`,
  `"2"`, ...) to the generated anchor ID. The caller injects these IDs
  onto the materialised section UIs so the in-page anchor targets match
  the TOC links.

Splitting "build IDs" from "render aside" lets the page materialiser
apply IDs to sections without re-walking the descriptor tree.

## Usage

``` r
build_toc_from_page(page, page_id = page$id)
```

## Arguments

- page:

  A `phs_page` descriptor (the un-materialised one - we only need access
  to `page$children` and each child's title).

- page_id:

  Page identifier used to derive deterministic IDs for the disclosure
  toggle and nav. Defaults to `page$id`; the parameter is exposed so the
  materialiser can pass the resolved page id when descriptors omit one.

## Value

A list with `aside` and `section_ids`.
