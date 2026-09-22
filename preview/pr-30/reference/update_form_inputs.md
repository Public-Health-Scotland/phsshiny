# Update all form inputs with values or defaults

Update all form inputs with values or defaults

## Usage

``` r
update_form_inputs(session, ns, values, children)
```

## Arguments

- session:

  Shiny session.

- ns:

  Namespace function.

- values:

  Named list of field_id -\> value. Can be empty list to reset all
  fields to their defaults.

- children:

  List of form descriptors.
