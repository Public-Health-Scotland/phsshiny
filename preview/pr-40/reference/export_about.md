# Describe an export

Describe an export

## Usage

``` r
export_about(
  title,
  subtitle,
  metadata,
  filter_lines,
  rows = "shown",
  exported = Sys.Date()
)
```

## Arguments

- title, subtitle:

  Character or `NULL`. The component's title and subtitle.

- metadata:

  Named list or `NULL`. The component's metadata. Reads `source`,
  `data_period` and `notes`.

- filter_lines:

  Character vector from
  [`export_filter_lines()`](https://code.publichealthscotland.scot/phsshiny/reference/export_filter_lines.md).

- rows:

  `"shown"` or `"all"`.

- exported:

  Date the file was made.

## Value

A named list.
