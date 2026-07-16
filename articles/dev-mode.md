# Developer mode

This is an app producer feature, but is provisional. The functions work,
but are being reworked, so they are currently held back from the
function reference. Treat this article as a preview.

## Why dev mode exists

phsshiny ships diagnostics that are useful while iterating on the
framework but unwelcome on a deployed app, such as SCSS-parsing fallback
notices, state-file resolution hints, and future accessibility audits. A
single switch
([`phs_dev_mode()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_mode.md))
decides whether they fire.

The default is sensible:

- [`interactive()`](https://rdrr.io/r/base/interactive.html) sessions
  resolve to `TRUE` — developers see the diagnostics they’re iterating
  on.
- Non-interactive sessions (Posit Connect, automated scripts) resolve to
  `FALSE` — production stays quiet.

## Resolution order

[`phs_dev_mode()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_mode.md)
walks three sources and returns the first match:

1.  **`options("phsshiny.dev_mode")`** — explicit override, highest
    priority. Set this from your `.Rprofile` to lock dev mode on for
    your local sessions, or use
    [`phs_dev_mode_set()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_mode_set.md)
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
[`phs_dev_inform()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_inform.md):

``` r
phs_dev_inform(c(
  "SCSS parsing failed - falling back to bundled YAML tokens.",
  "i" = "{conditionMessage(e)}"
))
```

[`phs_dev_inform()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dev_inform.md)
is a silent no-op when dev mode is off, and routes through
[`cli::cli_inform()`](https://cli.r-lib.org/reference/cli_abort.html)
with rate-limiting when on, so a reactive loop can fire the same
diagnostic without spamming the console.

## What dev mode surfaces today

| Diagnostic                             | Where                                                                                     | Behaviour when off                                                             |
|----------------------------------------|-------------------------------------------------------------------------------------------|--------------------------------------------------------------------------------|
| SCSS parse failure                     | [`phs_theme()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme.md) | Silently falls back to the bundled YAML token map.                             |
| State-file schema hints                | `R/publication_state.R` (planned)                                                         | YAML schema mismatches still error, only the “did you mean …” hints are gated. |
| Filter announcer build errors          | `materialise.phs_control_panel`                                                           | Always logged regardless of dev mode (these signal real bugs).                 |
| Future contrast / accessibility audits | `R/utils_theme.R` (planned)                                                               | Audits don’t run, computed-style checks are skipped.                           |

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
