# Export control for a chart (in development)

Builds the "Export image" control for the active chart engine, the
download counterpart to
[`build_chart_output()`](https://code.publichealthscotland.scot/phsshiny/reference/build_chart_output.md).

Static charts are redrawn on the server into a PNG, so the control is a
Shiny download link served by
[`write_chart_png()`](https://code.publichealthscotland.scot/phsshiny/reference/write_chart_png.md).
Plotly charts are already drawn in the reader's browser, so the control
is a plain button that asks plotly to write the image there. That path
needs no browser or document converter on the server, takes no server
time, and captures the chart exactly as the reader sees it.

## Usage

``` r
build_chart_export_control(download_id, engine, chart_output_id, file_stem)
```

## Arguments

- download_id:

  Character. The (already namespaced) id for the control. For the plot
  engine this is the id of the download handler.

- engine:

  Character. Chart engine, `"plot"` or `"plotly"`.

- chart_output_id:

  Character. The (already namespaced) id of the chart output, which the
  browser export reads the drawn chart from.

- file_stem:

  Character. File name without date or extension, from
  [`export_file_stem()`](https://code.publichealthscotland.scot/phsshiny/reference/export_file_stem.md).

## Value

An htmltools tag.
