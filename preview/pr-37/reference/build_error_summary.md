# Build error summary UI for form-level display

Build error summary UI for form-level display

## Usage

``` r
build_error_summary(errors, ns = identity, children = NULL)
```

## Arguments

- errors:

  Named list of field_id -\> error message.

- ns:

  Namespace function for building correct element IDs.

- children:

  List of form descriptor children (used to look up labels).

## Value

An htmltools tagList.
