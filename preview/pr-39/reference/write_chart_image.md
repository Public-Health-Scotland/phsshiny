# Draw a static chart into an image file

Redraws the chart at the size the reader chose. When `about` is given,
the title and subtitle go above the plot and one line of attribution
goes below it. A ggplot carries these through `labs()`, which keeps its
own layout. Base R graphics carries them through the outer margins
instead.

## Usage

``` r
write_chart_image(file, render_func, data, format, width, height, about = NULL)
```

## Arguments

- file:

  Character. Path to write.

- render_func:

  Function drawing the chart from `data`.

- data:

  Data frame to draw.

- format:

  `"png"` or `"svg"`.

- width, height:

  Integer pixels.

- about:

  List from
  [`export_about()`](https://code.publichealthscotland.scot/phsshiny/reference/export_about.md),
  or `NULL` for the plot alone.

## Value

Invisibly `NULL`.
