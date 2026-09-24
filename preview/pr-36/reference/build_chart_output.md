# Chart output placeholder for the active engine (in development)

UI counterpart to
[`render_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/render_chart.md).
Returns the output placeholder for the active chart engine. The sole
call site for chart UI construction, so a new engine adds its output
binding here once.

## Usage

``` r
build_chart_output(id, engine = "plot", height = "400px")
```

## Arguments

- id:

  Character. The (already namespaced) output id.

- engine:

  Character. Chart engine, `"plot"` or `"plotly"`.

- height:

  Character. CSS height of the chart area.

## Value

An htmltools tag for the chart output.
