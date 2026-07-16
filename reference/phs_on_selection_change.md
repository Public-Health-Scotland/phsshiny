# Subscribe to changes in a selection slot

Registers an observer that fires \`fn(value)\` whenever the slot's value
changes. Returns the underlying observer handle so callers can
\`destroy()\` it if needed.

## Usage

``` r
phs_on_selection_change(id, fn, session = shiny::getDefaultReactiveDomain())
```

## Arguments

- id:

  Character. The slot key.

- fn:

  A function taking the new value as its single argument.

- session:

  A Shiny session.

## Value

A Shiny observer handle.

## See also

Other selection:
[`phs_read_selection()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_selection.md),
[`phs_set_selection()`](https://public-health-scotland.github.io/phsshiny/reference/phs_set_selection.md)
