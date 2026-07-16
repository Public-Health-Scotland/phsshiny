# Table output placeholder for the active engine (in development)

UI counterpart to
[`phs_render_table()`](https://public-health-scotland.github.io/phsshiny/reference/phs_render_table.md).
Returns the output placeholder for the active table engine. The sole
call site for table UI construction, so a new engine swaps its output
binding here once.

## Usage

``` r
phs_table_output(id, engine = "dt")
```

## Arguments

- id:

  Character. The (already namespaced) output id.

- engine:

  Character. Table engine. Only `"dt"` is supported today.

## Value

An htmltools tag for the table output.
