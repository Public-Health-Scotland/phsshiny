# The Download button for a chart or table

The Download button for a chart or table

## Usage

``` r
build_export_button(namespaced_id, kind, x)
```

## Arguments

- namespaced_id:

  Character. The component's namespaced id.

- kind:

  `"chart"` or `"table"`.

- x:

  The descriptor.

## Value

A tag list: the button, then the hidden download link the dialog fetches
prepared files through.
