# Developer mode

This is an app producer feature, but is provisional. The functions work,
but are being reworked, so they are currently held back from the
function reference. Treat this article as a preview.

## Why dev mode exists

phsshiny ships diagnostics that are useful while iterating on the
framework but unwelcome on a deployed app, such as SCSS-parsing fallback
notices, state-file resolution hints, and future accessibility audits. A
single switch
([`phs_dev_mode()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dev_mode.md))
decides whether they fire.

The default is sensible:

- [`interactive()`](https://rdrr.io/r/base/interactive.html) sessions
  resolve to `TRUE` — developers see the diagnostics they’re iterating
  on.
- Non-interactive sessions (Posit Connect, automated scripts) resolve to
  `FALSE` — production stays quiet.

## Resolution order

[`phs_dev_mode()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dev_mode.md)
walks three sources and returns the first match:

1.  **`options("phsshiny.dev_mode")`** — explicit override, highest
    priority. Set this from your `.Rprofile` to lock dev mode on for
    your local sessions, or use
    [`phs_dev_mode_set()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dev_mode_set.md)
    in code.
2.  **`Sys.getenv("PHSSHINY_DEV_MODE")`** — deployment override. Posit
    Connect lets you set environment variables per app, setting
    `PHSSHINY_DEV_MODE=0` keeps the diagnostics off even if a deploy
    accidentally runs `phs_dev_mode_set(TRUE)`. Values `"1"`, `"TRUE"`,
    `"true"`, `"yes"`, `"on"` count as on. Values `"0"`, `"FALSE"`,
    `"false"`, `"no"`, `"off"` count as off. Any other value falls
    through.
3.  **[`interactive()`](https://rdrr.io/r/base/interactive.html)** —
    defaults to on in an R session, off in `Rscript` and similar.

The framework **does not** infer the platform from environment variables
like `RSTUDIO_CONNECT` or `RSC_*`. If you want server-specific
behaviour, `PHSSHINY_DEV_MODE=0` must be set explicitly on the
application environment-variables settings page.

## Usage

``` r
# Check the current state
phs_dev_mode()

# Force on for the current session
phs_dev_mode_set(TRUE)

# Force off
phs_dev_mode_set(FALSE)

# Clear the override and revert to env / interactive() resolution
phs_dev_mode_set(NULL)
```

Internal code that wants to emit a dev-only diagnostic uses
[`dev_inform()`](https://code.publichealthscotland.scot/phsshiny/reference/dev_inform.md):

``` r
dev_inform(c(
  "SCSS parsing failed - falling back to bundled YAML tokens.",
  "i" = "{conditionMessage(e)}"
))
```

[`dev_inform()`](https://code.publichealthscotland.scot/phsshiny/reference/dev_inform.md)
is a silent no-op when dev mode is off, and routes through
[`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html)
with rate-limiting when on, so a reactive loop can fire the same
diagnostic without spamming the console.

## What dev mode surfaces today

| Diagnostic                             | Where                                                                                                                                                                                                                                                      | Behaviour when off                                                                                                                                                                                                              |
|----------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| SCSS parse failure                     | [`phs_theme()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_theme.md)                                                                                                                                                                    | Silently falls back to the bundled YAML token map.                                                                                                                                                                              |
| State-file schema hints                | `R/publication_state.R` (planned)                                                                                                                                                                                                                          | YAML schema mismatches still error, only the “did you mean …” hints are gated.                                                                                                                                                  |
| Filter announcer build errors          | `materialise.phs_control_panel`                                                                                                                                                                                                                            | Always logged regardless of dev mode (these signal real bugs).                                                                                                                                                                  |
| Future contrast / accessibility audits | `R/utils_theme.R` (planned)                                                                                                                                                                                                                                | Audits don’t run, computed-style checks are skipped.                                                                                                                                                                            |
| Error detail                           | [`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md), applied via the app’s `onStart` hook (a function Shiny runs automatically at a fixed point in an app’s life, here immediately before it starts serving) | Sets `shiny.sanitize.errors`, so deployed apps show a generic message instead of raw R error text - which can otherwise leak object names, column names and server paths to end users. With dev mode on, full errors are shown. |

### When `shiny.sanitize.errors` is actually set

Building an app object
([`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md),
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md),
[`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md))
does **not** touch `options("shiny.sanitize.errors")`. The option is
only set when the app is actually *started* -
[`shiny::shinyApp()`](https://rdrr.io/pkg/shiny/man/shinyApp.html)’s
`onStart` hook fires once, immediately before `runApp()` starts serving
requests, and reads
[`phs_dev_mode()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dev_mode.md)
at that moment. Two things follow:

- Constructing an app purely for inspection (as tests do) leaves the
  option untouched, and building several apps in the same process never
  leaves a stale setting behind - whichever app you actually run is the
  one whose dev-mode state applies.
- A
  [`phs_dev_mode_set()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dev_mode_set.md)
  call made any time up to the moment `runApp()` is called is honoured,
  even if it happens after the app object was built.

This is deliberately unconditional. An explicit, bypassing
`options(shiny.sanitize.errors = ...)` call made before `runApp()` is
**not** respected - it is overwritten as soon as the app starts. If you
want non-default behaviour, use
[`phs_dev_mode_set()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dev_mode_set.md)
(or `PHSSHINY_DEV_MODE`) rather than setting the raw Shiny option
directly. `onStart` reads that live. This differs from the `bslib` guard
below, which only ever runs once at package load and has no
phsshiny-level lever of its own - see the comment above Step 10 in
`R/build_app_core.R` for the full reasoning.

## bslib contrast warnings

`bslib::color_contrast_warnings` fires informational messages for every
Bootstrap utility class whose default foreground/background pair fails
the WCAG AA contrast ratio. PHS apps don’t use most of those classes
directly, so the warnings were noisy without being useful. Two changes
let phsshiny stay quiet without losing the safety net:

1.  **Palette aliasing** — `inst/sass/phs-base.scss` aliases every named
    Bootstrap colour (`$blue`, `$pink`, `$indigo`, `$cyan`, …) onto a
    PHS token, so any utility class an app does use already meets PHS’s
    AAA contrast target.

2.  **Conservative suppression** — `.onLoad()` sets
    `options(bslib.color_contrast_warnings = FALSE)` unless the consumer
    has already set it explicitly. Override locally to re-enable while
    developing custom utility-class combinations:

    ``` r
    # In your .Rprofile or at the top of an interactive session
    options(bslib.color_contrast_warnings = TRUE)
    library(phsshiny)
    ```

## Other Shiny dev-time signals

Shiny’s [`shiny::devmode()`](https://rdrr.io/pkg/shiny/man/devmode.html)
emits four additional informational messages that phsshiny does **not**
suppress, because they’re tied to choices the app producer should make
themselves rather than the package:

- *“Using legacy autoreload”* — flip with
  `options(shiny.autoreload = TRUE)`.
- *“Using full shiny javascript file”* — flip with
  `options(shiny.minified = TRUE)`.
- *“Disabling the use of bslib precompiled themes”* — flip with
  `options(bslib.precompiled = TRUE)` once you’re done iterating on
  SCSS.

Put any of these in the local `.Rprofile` rather than the package-level.
