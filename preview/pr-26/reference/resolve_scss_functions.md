# Resolve SCSS function expressions to concrete values

Resolves expressions like \`map-get(\$phs-spacing-scale, 4)\` to their
computed values (e.g., \`16px\`). Falls through for values that are not
SCSS function calls.

## Usage

``` r
resolve_scss_functions(value, spacing_base = 4)
```

## Arguments

- value:

  Character string. A value that may contain SCSS function calls.

- spacing_base:

  Numeric. Base spacing unit in pixels. Default 4.

## Value

Character string. The resolved value, or the original if not an SCSS
function.
