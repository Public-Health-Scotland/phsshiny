# Check download settings sent by the browser

The browser is not trusted to send only what the dialog offered. Each
field is checked against what the component allows, and anything else is
refused with a message the dialog shows to the reader.

## Usage

``` r
check_export_settings(settings, target)
```

## Arguments

- settings:

  List parsed from the browser message.

- target:

  List describing the component: `kind` (`"chart"` or `"table"`),
  `engine`, `allow_all_rows` and `svg_available`.

## Value

A list with `what`, `format`, `width`, `height`, `annotate`, `rows` and
`filename`. The file name includes its extension.
