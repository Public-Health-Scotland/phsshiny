# Write data to a CSV or Excel file

CSV holds the data alone, so any tool reads it without surprises. Excel
adds an "About this data" sheet from
[`export_about_frame()`](https://code.publichealthscotland.scot/phsshiny/reference/export_about_frame.md).

## Usage

``` r
write_data_file(file, data, format, about)
```

## Arguments

- file:

  Character. Path to write.

- data:

  Data frame.

- format:

  `"csv"` or `"xlsx"`.

- about:

  List from
  [`export_about()`](https://code.publichealthscotland.scot/phsshiny/reference/export_about.md).

## Value

Invisibly `NULL`.
