# Get the current theme mode

Retrieves the current theme mode from a Shiny session. Returns "light"
if no toggle is present or if the value cannot be determined.

## Usage

``` r
phs_get_theme_mode(input, id = "phs_theme_mode")
```

## Arguments

- input:

  The Shiny input object.

- id:

  Character string. The ID of the theme mode selector. Default:
  "phs_theme_mode".

## Value

Character string: "light", "dark", or "auto".

## See also

Other theme:
[`phs_theme()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme.md),
[`phs_theme_mode_selector()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme_mode_selector.md)

## Examples

``` r
if (FALSE) { # \dontrun{
server <- function(input, output, session) {
  observe({
    mode <- phs_get_theme_mode(input)
    message("Current theme mode: ", mode)
  })
}
} # }
```
