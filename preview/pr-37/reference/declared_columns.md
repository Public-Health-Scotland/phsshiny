# The shape a component can show before its data is read

`declared_columns()` gives the column names, `declared_numeric()` the
columns a table will right-align because it stores them as numbers, and
`declared_rows()` the number of rows. Each answers `NULL` when nothing
can be known yet.

## Usage

``` r
declared_columns(data)

declared_numeric(data)

declared_rows(data)

build_table_skeleton(
  output_id,
  columns = NULL,
  numeric = NULL,
  rows = 10L,
  paged = TRUE
)

build_chart_skeleton(output_id)

build_kpi_skeleton(output_id)
```

## Arguments

- data:

  Whatever a component holds: a declaration, a data frame, a function,
  or `NULL`.

- output_id:

  The id of the output the placeholder stands in for.

- columns:

  Column names, or `NULL` when they are not known.

- numeric:

  The columns the table will right-align.

- rows:

  How many rows to reserve.

- paged:

  Whether the table will show its row count and page buttons.

## Value

A character vector of column names, an integer row count, or `NULL` when
nothing can be known yet.
