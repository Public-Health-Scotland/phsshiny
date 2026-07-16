# Build a history-table section for an about page

Returns a
[`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md)
containing the table when the history is non-empty; returns `NULL`
otherwise so callers can drop it from the section list with a single
`Filter(Negate(is.null), ...)`.

## Usage

``` r
build_history_section(schema_name, entries)
```

## Arguments

- schema_name:

  Character. Schema key (`"app_history"` or `"data_history"`). Used to
  look up the display config in `.history_display_configs`.

- entries:

  List of state-file entries.

## Value

A `phs_section` descriptor, or `NULL`.
