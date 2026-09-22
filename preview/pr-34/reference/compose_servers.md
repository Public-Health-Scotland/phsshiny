# Compose multiple server functions into one

Takes a list of materialise results (each with a `$server` element) and
composes all non-NULL server functions into a single server function.

## Usage

``` r
compose_servers(results)
```

## Arguments

- results:

  List. Each element should have a `$server` element (function or NULL).

## Value

A single server function with signature
`function(input, output, session)`, or `NULL` if no server functions
exist.
