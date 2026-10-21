# Read the configuration reference from the default yaml's comments

Walks `inst/config/default-config.yml` line by line. Every leaf key is
described either by a trailing comment on its own line or by the comment
lines directly above it. The article
[`vignette("configuration")`](https://code.publichealthscotland.scot/phsshiny/articles/configuration.md)
renders the result, and a test keeps every key described, so the
documentation is the file rather than a copy of it.

## Usage

``` r
config_reference(path = default_config_path())
```

## Arguments

- path:

  Path to the yaml file to read. Defaults to the package's own
  `inst/config/default-config.yml`, by way of `default_config_path()`.
  Tests point this at a small temporary file to exercise the parser
  without touching the real defaults.

## Value

A data frame with columns `key`, `default` and `description`, one row
per leaf key.
