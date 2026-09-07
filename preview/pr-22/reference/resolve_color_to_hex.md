# Resolve SCSS colour reference to hex value

Resolve SCSS colour reference to hex value

## Usage

``` r
resolve_color_to_hex(
  color_ref,
  variables,
  max_depth = 10,
  .seen = character(0)
)
```

## Arguments

- color_ref:

  Character string. Colour reference (e.g., "\$phs-purple" or variable
  name).

- variables:

  List. All parsed SCSS variables.

## Value

Character string. Hex colour value or original value if not resolvable.
