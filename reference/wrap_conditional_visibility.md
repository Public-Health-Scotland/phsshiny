# Wrap an input in a conditional-visibility container

When `descriptor$visible_when` is a function, wraps the input in a div
whose `display` is toggled by the form module's visibility observer. The
container carries `data-field-id` so client-side code and server
observers can locate it. If `visible_when` is `NULL`, the input is
returned unchanged (no overhead).

## Usage

``` r
wrap_conditional_visibility(ui, descriptor, ns)
```

## Arguments

- ui:

  The input UI.

- descriptor:

  The input descriptor.

- ns:

  Namespace function.
