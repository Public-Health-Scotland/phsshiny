# The sidebar footer

The sidebar footer

## Usage

``` r
build_filter_footer(ns, apply_ui, reset_ui, batch_mode)
```

## Arguments

- ns:

  Namespace function of the page.

- apply_ui:

  Apply button tag, or `NULL` in instant mode.

- reset_ui:

  The "Reset all" group with its confirmation, or `NULL` when the panel
  holds no filters to reset.

- batch_mode:

  Logical.

## Value

A tag, or `NULL` when a panel holds only switches. Apply and Reset all
both act on filters, so there is nothing for the footer strip to show.
