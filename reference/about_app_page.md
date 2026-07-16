# Generate an "About this app" page

Creates a `phs_page` descriptor containing information about the
application: description, purpose, contact details, and (when supplied)
a release-history table sourced from `meta/phs-app-history.yml`.

Either prose-from-metadata OR a non-empty release history is enough to
produce the page - apps that only commit `phs-app-history.yml` but no
`description` / `contact` still get an about-app page populated from the
file.

## Usage

``` r
about_app_page(config = NULL, metadata = list(), app_release_history = list())
```

## Arguments

- config:

  List or `NULL`. App configuration.

- metadata:

  Named list. App metadata. Uses `description` and `contact` fields.

- app_release_history:

  List. Output of
  [`phs_read_app_history()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_app_history.md).
  Newest first. Default [`list()`](https://rdrr.io/r/base/list.html) (no
  history).

## Value

A `phs_page` descriptor with `id = "about"`, or `NULL` if neither prose
metadata nor history exists.
