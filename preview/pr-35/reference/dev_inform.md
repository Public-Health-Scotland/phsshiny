# Emit a developer-facing diagnostic message (in development)

Internal helper. Routes through
[`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html)
when dev mode is active and is a silent no-op otherwise. Use this in
preference to [`warning()`](https://rdrr.io/r/base/warning.html) /
[`message()`](https://rdrr.io/r/base/message.html) for diagnostics that
are useful only while iterating on the framework.

[`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html)
fills in any `{name}` placeholder in its message with the value of a
variable called `name` (a substitution technique often called "glue").
Left to its own default it would look that variable up inside
`dev_inform()` itself, not in whoever called `dev_inform()`. Passing
`.envir = parent.frame()` here fixes the lookup to point at the real
caller instead.

When a message embeds content this package did not write itself (e.g. an
upstream
[`conditionMessage()`](https://rdrr.io/r/base/conditions.html)), bind it
to a local variable and pass the variable as the value instead of
splicing it into the template, because a stray brace in that content
would otherwise be parsed as a placeholder and can error.

## Usage

``` r
dev_inform(..., .frequency = "regularly", .id = NULL)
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

- .id:

  Character or `NULL`. The `.frequency_id` passed to
  [`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html).
  Defaults to `NULL`, which hashes `list(...)` so distinct messages get
  independent throttle windows (see *Per-call-site throttling*). Supply
  an explicit `.id` when two call sites pass literally the same template
  text but should still be throttled independently.

## Per-call-site throttling

Each call site needs its own `.frequency_id`, because rlang does not
tell recurring diagnostics apart on its own. Without one, firing any
single diagnostic silences every other one for the rest of an 8-hour
window. Defaulting `.id` to a hash of the message content gives each
distinct literal template its own window automatically. Pass `.id`
explicitly only when two call sites share one literal template but
should stay independent, as
[`apply_filter_set()`](https://code.publichealthscotland.scot/phsshiny/reference/apply_filter_set.md)
does.
