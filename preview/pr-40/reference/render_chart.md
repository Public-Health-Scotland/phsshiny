# Render a chart through the active engine (in development)

Single seam over chart rendering. Reads the data via `data_fn` inside
the render expression (so reactivity is preserved), shows a friendly
message in place of the chart when the filtered data is empty, then
draws through the active engine.

## Usage

``` r
render_chart(
  output,
  id,
  data_fn,
  render_func,
  engine = "plot",
  alt_text = "",
  set_ctx = NULL
)
```

## Arguments

- output:

  The Shiny `output` object.

- id:

  Character. The (already namespaced) output id to assign.

- data_fn:

  Function returning the data frame to draw. Called inside the render
  expression so it tracks reactive dependencies.

- render_func:

  Function. Draws the chart from the filtered data, passed as its only
  argument.

- engine:

  Character. Chart engine, `"plot"` or `"plotly"`.

- alt_text:

  Character. Alt text for the static plot. Ignored by plotly, which
  carries its own accessibility layer.

- set_ctx:

  Optional function called at the top of the render expression (used to
  set the render-time page context).

## Value

Invisibly `NULL` - called for the side effect of assigning
`output[[id]]`.
