# Resolve function-based field values

Walks the form descriptor tree and, for any input whose `value` is a
function, calls it (passing `session`) and updates the Shiny input with
the result. Static values are ignored (they are already rendered
server-side by Shiny).

## Usage

``` r
resolve_function_values(session, ns, children)
```

## Arguments

- session:

  Shiny session.

- ns:

  Namespace function.

- children:

  List of form descriptors.
