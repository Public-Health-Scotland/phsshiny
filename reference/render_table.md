# Render a data table through the active engine (in development)

Single seam over table rendering. Reads the data via `data_fn` inside
the render expression (so reactivity is preserved), builds engine
options via `options_fn`, and renders through the active engine.

Client-side rendering (`server = FALSE`, the default) is required behind
reverse proxies. `server = TRUE` opts a single table into server-side
processing but is reliant on the server just now.

## Usage

``` r
render_table(
  output,
  id,
  data_fn,
  options_fn = NULL,
  server = FALSE,
  engine = "dt",
  escape = TRUE,
  set_ctx = NULL
)
```

## Arguments

- output:

  The Shiny `output` object.

- id:

  Character. The (already namespaced) output id to assign.

- data_fn:

  Function returning the data frame to render. Called inside the render
  expression so it tracks reactive dependencies.

- options_fn:

  Function mapping the data frame to a DT options list. Defaults to
  [`build_dt_options()`](https://code.publichealthscotland.scot/phsshiny/reference/build_dt_options.md)
  with package defaults. When `server = TRUE` the seam sets `searching`
  to `FALSE` and removes the search box from `dom` whatever this
  function returns.

- server:

  Logical. `FALSE` (default) renders client-side.

- engine:

  Character. Table engine. Only `"dt"` today.

- escape:

  Logical. Forwarded to `DT::datatable(escape = )`. `TRUE` by default,
  so markup in a free-text column renders as text rather than running on
  the page.

- set_ctx:

  Optional function called at the top of the render expression (used to
  set the render-time page context).

## Value

Invisibly `NULL` - called for the side effect of assigning
`output[[id]]`.
