# Dispatch form submission

Handles form submission for both callback and declarative modes.

## Usage

``` r
dispatch_submit(on_submit, values, session, action = "submit")
```

## Arguments

- on_submit:

  Function or `phs_action` descriptor.

- values:

  Named list of form values.

- session:

  Shiny session.

- action:

  Character. The action button ID that triggered submission.
