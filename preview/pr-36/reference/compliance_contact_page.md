# Generate a contact page

Creates a `phs_page` descriptor containing contact information for the
application. Uses structured contact data from metadata and additional
information from the template.

## Usage

``` r
compliance_contact_page(config = NULL, metadata = list())
```

## Arguments

- config:

  List or `NULL`. App configuration.

- metadata:

  Named list. App metadata including `contact` with `name` and `email`
  fields.

## Value

A `phs_page` descriptor.
