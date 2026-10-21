# One scope group in the sidebar

One scope group in the sidebar

## Usage

``` r
build_filter_group(ns, key, label, description = NULL, items, extra = NULL)
```

## Arguments

- ns:

  Namespace function of the page.

- key:

  Character. Group key sent with the group reset, for example `"global"`
  or `"page"`.

- label:

  Character. The legend.

- description:

  Character or `NULL`. A second line under the legend saying what the
  group applies to.

- items:

  List of wrapped filter tags.

- extra:

  Optional tag placed after the items (the "Edit filters" menu).

## Value

A `<fieldset>` tag.
