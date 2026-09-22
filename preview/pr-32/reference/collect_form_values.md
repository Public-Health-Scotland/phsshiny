# Collect all form values from Shiny inputs

Recursively walks the form descriptor tree and reads each input's
current value from the Shiny input object.

## Usage

``` r
collect_form_values(input, children, ns = identity)
```

## Arguments

- input:

  Shiny input object.

- children:

  List of form descriptors (inputs, sections, steps).

## Value

Named list of field_id -\> value.
