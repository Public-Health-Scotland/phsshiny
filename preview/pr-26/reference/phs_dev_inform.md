# Emit a developer-facing diagnostic message (in development)

Internal helper. Routes through
[`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html)
when dev mode is active and is a silent no-op otherwise. Use this in
preference to [`warning()`](https://rdrr.io/r/base/warning.html) /
[`message()`](https://rdrr.io/r/base/message.html) for diagnostics that
are useful only while iterating on the framework.

## Usage

``` r
phs_dev_inform(..., .frequency = "regularly")
```

## Arguments

- ...:

  Arguments forwarded to
  [`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html).

- .frequency:

  Forwarded to
  [`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html)
  (defaults to "regularly" - suppresses runaway repeat messages in
  reactive contexts).
