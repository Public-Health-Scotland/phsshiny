# Resolve a section width to a 1-12 integer span

Maps the named fractions used by `phs_section(width = ...)` onto
grid-column counts on the dashboard's 12-column bento grid. Integers in
the range 1-12 pass through; any other value is rejected with a
descriptive error so consumers get a clear hint about the supported
vocabulary.

## Usage

``` r
resolve_section_width(width)
```

## Arguments

- width:

  Character (named fraction) or integer (1-12).

## Value

Integer span (1-12).
