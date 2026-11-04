# Record a component that offers downloads

Each entry is an environment so the prepare step can store the path of
the file it wrote where the component's download handler reads it.

## Usage

``` r
register_export(session, component_id, entry)
```

## Arguments

- session:

  Shiny session.

- component_id:

  Character. The namespaced component id, the same string the dialog
  sends.

- entry:

  Environment with `kind`, `engine`, `allow_all_rows`, `get_data`,
  `get_all_data`, `render_func`, `about` (a function of `rows`),
  `set_ctx` and `prepared`.

## Value

Invisibly `entry`.
