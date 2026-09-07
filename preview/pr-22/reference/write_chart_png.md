# Write a chart to a PNG file for download (in development)

Download counterpart to
[`render_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/render_chart.md).
Re-draws the chart into a PNG device. Plotly takes a different path
because plotly objects are htmlwidgets rather than base graphics, so
webshot2 captures them when available. An empty filter result becomes a
"no data" image so the download is something a user can open rather than
a broken file.

## Usage

``` r
write_chart_png(file, render_func, data_fn, engine = "plot")
```

## Arguments

- file:

  Character. The path to write the PNG to.

- render_func:

  Function. Draws the chart from the data.

- data_fn:

  Function returning the data frame to draw.

- engine:

  Character. Chart engine, `"plot"` or `"plotly"`.

## Value

Invisibly `NULL`.
