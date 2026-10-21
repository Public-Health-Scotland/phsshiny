# Whether the server can draw SVG files

Checked while building every chart and table card, and again on every
download request, so the underlying probe is run once per process and
cached rather than opening a device on every call. The result cannot
change while the process is running.

## Usage

``` r
export_svg_available()
```

## Value

Logical.
