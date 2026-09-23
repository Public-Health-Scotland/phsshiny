# Lay out a page's header, contents list, content and filter sidebar

A page with a contents list or a filter sidebar is a grid, with the page
header lifted out of `<main>` so it spans the columns. A page with
neither is `<main>` alone, with the header as its first child. The grid
records the width at which the contents list becomes a column, which is
wider when a sidebar shares the row.

## Usage

``` r
assemble_page_grid(
  page_id,
  header,
  toc_aside,
  main_children,
  sidebar = NULL,
  main_class = "phs-main-content"
)
```

## Arguments

- page_id:

  Character.

- header:

  The page header tag.

- toc_aside:

  Contents list tag or `NULL`.

- main_children:

  List of tags for `<main>`, without the header.

- sidebar:

  Filter sidebar tag or `NULL`.

- main_class:

  Character. Classes for `<main>`.

## Value

A tag.
