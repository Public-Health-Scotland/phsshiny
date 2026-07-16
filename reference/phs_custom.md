# Create a custom UI escape hatch

Allows advanced users to inject arbitrary Shiny UI and server code into
a PHS application. Use this when the standard content descriptors do not
cover your use case.

## Usage

``` r
phs_custom(ui, server = NULL)
```

## Arguments

- ui:

  A Shiny UI element (`tagList`, `tags$div`, etc.), or a function taking
  a namespace function `ns` and returning UI.

- server:

  A function with signature `function(input, output, session)`, or
  `NULL` if no server logic is needed.

## Value

An object of class `c("phs_custom", "phs_content")`.

## See also

[`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md)

Other content:
[`phs_banner()`](https://public-health-scotland.github.io/phsshiny/reference/phs_banner.md),
[`phs_chart()`](https://public-health-scotland.github.io/phsshiny/reference/phs_chart.md),
[`phs_kpi()`](https://public-health-scotland.github.io/phsshiny/reference/phs_kpi.md),
[`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md),
[`phs_table()`](https://public-health-scotland.github.io/phsshiny/reference/phs_table.md),
[`phs_text()`](https://public-health-scotland.github.io/phsshiny/reference/phs_text.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_custom(
  ui = shiny::sliderInput("n", "N", 1, 100, 50),
  server = function(input, output, session) {
    # Custom server logic
  }
)
} # }
```
