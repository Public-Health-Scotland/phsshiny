# PHS application banner

Creates an application-wide banner displayed between navbar and header.
Used for notifying users about app status (test version, prerelease,
beta, etc.).

Pass to app builders via the \`banner\` parameter: “\`r phs_publication(
title = "My App", banner = phs_banner(type = "test", dismissible =
TRUE), ... ) “\`

## Usage

``` r
phs_banner(type = "test", message = NULL, dismissible = FALSE)
```

## Arguments

- type:

  Character. Banner type: - \`"test"\`: warning banner for test/staging
  environments - \`"prerelease"\`: warning banner for early
  access/preview - \`"beta"\`: info banner for beta testing phase -
  \`"development"\`: info banner for development/demo instances -
  \`"custom"\`: custom styling with user-defined message

- message:

  Character. Banner message text. If NULL, uses default for type.

- dismissible:

  Logical. Allow users to dismiss the banner (no session persistence).
  Default FALSE.

## Value

A \`phs_banner\` object (htmltools tag with special class)

## See also

Other content:
[`phs_chart()`](https://public-health-scotland.github.io/phsshiny/reference/phs_chart.md),
[`phs_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_custom.md),
[`phs_kpi()`](https://public-health-scotland.github.io/phsshiny/reference/phs_kpi.md),
[`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md),
[`phs_table()`](https://public-health-scotland.github.io/phsshiny/reference/phs_table.md),
[`phs_text()`](https://public-health-scotland.github.io/phsshiny/reference/phs_text.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Test banner (dismissible)
phs_publication(
  title = "Test App",
  banner = phs_banner(type = "test", dismissible = TRUE)
)

# Prerelease banner with custom message
phs_publication(
  title = "Preview App",
  banner = phs_banner(
    type = "prerelease",
    message = "Early access - Final release on 20 Feb 2026"
  )
)

# No banner (default)
phs_publication(title = "Production App")
} # }
```
