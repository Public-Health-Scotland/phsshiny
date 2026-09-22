# The per-session bundle store

An environment held on `session$userData`, created on first use. It
holds the filtered bundles a session has already built, so a second
component showing the same data gets the reactive the first one built
rather than one of its own.

## Usage

``` r
session_data_store(session)
```

## Arguments

- session:

  The Shiny session.

## Value

An environment.
