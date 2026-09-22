# Write a static chart to a PNG file for download (in development)

Server side of
[`build_chart_export_control()`](https://code.publichealthscotland.scot/phsshiny/reference/build_chart_export_control.md)
for the plot engine. Redraws the chart into a PNG device. An empty
filter result becomes a "no data" image so the download is something a
user can open rather than a broken file. Plotly charts never reach this
function because they export in the browser.

## Usage

``` r
write_chart_png(file, render_func, data_fn)
```

## Arguments

- file:

  Character. The path to write the PNG to.

- render_func:

  Function. Draws the chart from the data.

- data_fn:

  Function returning the data frame to draw.

## Value

Invisibly `NULL`.
