# Prepare a file for the download dialog

Prepare a file for the download dialog

## Usage

``` r
prepare_export(request, session)
```

## Arguments

- request:

  List from the browser with `request_id`, `component` and `settings`.

- session:

  Shiny session.

## Value

A reply list for the `phs-export-ready` message.
