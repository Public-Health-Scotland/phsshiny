# Resolve a bg/fg colour value that may be hex or a variable reference

Resolve a bg/fg colour value that may be hex or a variable reference

## Usage

``` r
resolve_bg_fg_color(value, all_vars)
```

## Arguments

- value:

  Character string. The colour value from parsed SCSS (may be hex, a
  bare variable name, or a `$`-prefixed reference).

- all_vars:

  Named list. All parsed SCSS variables.

## Value

Character string. Resolved hex colour.
