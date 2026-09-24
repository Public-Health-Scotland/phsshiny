# Create a data table descriptor

Defines a data table rendered via DT. Accepts either a static
`data.frame` or a function returning one (for reactive data). Tables
render inside a card with the optional caption + download button in the
header, the table body in the middle, and a metadata caption + "About
this data" link (when applicable) in the footer.

## Usage

``` r
phs_table(
  data,
  caption = NULL,
  subtitle = NULL,
  download = TRUE,
  download_all_rows = FALSE,
  metadata = NULL,
  page_length = 10L,
  searchable = FALSE,
  filters = "all",
  controls = NULL,
  server = FALSE
)
```

## Arguments

- data:

  A `data.frame`, a function returning a `data.frame` (for reactive data
  that depends on user inputs), or a
  [`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
  declaration. Components handed the same declaration, or the same data
  frame, share one read of it.

- caption:

  Character or `NULL`. Table title displayed in the card header,
  alongside the optional download button.

- subtitle:

  Character or `NULL`. Subtitle providing additional context, displayed
  below the caption in smaller, muted text.

- download:

  Logical. Show a "Download" button that opens the download dialog,
  where a reader chooses format, size, rows and file name. Default:
  `TRUE`.

- download_all_rows:

  Logical. Offer "All rows" in the download dialog as well as the rows
  currently shown. Leave `FALSE` for data that must only leave the app
  in its filtered form. Default: `FALSE`.

- metadata:

  Named list or `NULL`. Source / period / notes metadata for this table
  (e.g., `list(source = "SMR01", data_period = "2024-2026")`). Rendered
  as a small caption in the card footer; well-known keys (`source`,
  `data_period`, `update_frequency`, `notes`, `model`, `coverage`) get
  human-friendly labels, and anything else is title-cased automatically.
  When the host app has an "About data" page enabled (see
  [`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md)
  /
  [`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
  compliance config), an "About this data" link is shown opposite the
  metadata caption so readers can navigate to the metadata page.
  Default: `NULL` (no footer rendered).

- page_length:

  Integer. Number of rows per page. Default: 10.

- searchable:

  Logical. Whether to show a search box for filtering rows. Default:
  `FALSE`.

- filters:

  Character. Controls which page filters apply to this table:

  - `"all"` (default): Apply all page filters automatically

  - `c("filter1", "filter2")`: Apply only specified filters

  - `NULL`: Disable all filters for this table

- controls:

  Optional
  [`phs_control_panel()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_control_panel.md)
  descriptor that scopes a control panel to this table alone. Defaults
  to `NULL` (the table inherits page- and app-level controls per the
  `controls` argument).

- server:

  Logical. Whether the table is processed server-side. Default: `FALSE`
  (client-side). Client-side rendering serialises the rows into the page
  and is required behind proxies, such as those used on Posit Workbench
  and Connect, where server-side fails with a "DataTables ... Ajax
  error". Setting `server = TRUE` is for very large tables and is here
  for a future integration of other supporting technology.

## Value

An object of class `c("phs_table", "phs_content")`.

## See also

[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)

Other content:
[`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md),
[`phs_text_file()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text_file.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Table with automatic filtering (default)
phs_table(
  mtcars,
  caption = "Motor Trend Data",
  subtitle = "Automatically filtered by page filters"
)

# Table with specific filters only
phs_table(
  mtcars,
  caption = "Filtered by year only",
  filters = c("year") # Only apply "year" filter
)

# Table with no filtering
phs_table(
  mtcars,
  caption = "Unfiltered data",
  filters = NULL # Disable all filters
)
} # }
```
