# Extract all input descriptors from a form descriptor tree

Recursively collects all `phs_input` descriptors from a form's children,
including those nested inside sections, steps, and composites.

## Usage

``` r
extract_form_inputs(children)
```

## Arguments

- children:

  List of form descriptors.

## Value

Flat list of `phs_input` descriptors.
