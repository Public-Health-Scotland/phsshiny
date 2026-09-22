# Include custom Shiny UI the framework does not describe

Wraps your own Shiny UI, and optionally server code, so it can sit
alongside the standard content descriptors in a page or section. Reach
for it when the framework has no descriptor for what you need, such as a
bespoke input, a widget from another package, or a piece of
interactivity with its own server logic.

It is not the way to add prose or links. Prose and links to other pages
belong in
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md),
and tables, charts and indicators have their own descriptors. Content
passed here is used as given, so it gets none of the framework's
accessibility checks or styling unless you add them yourself.

## Usage

``` r
phs_custom(ui, server = NULL, data = NULL, metadata = NULL)
```

## Arguments

- ui:

  A Shiny UI element (`tagList`, `tags$div`, etc.), or a function taking
  a namespace function `ns` and returning UI.

- server:

  A function with signature `function(input, output, session)`, or
  `NULL` if no server logic is needed.

- data:

  A
  [`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
  declaration, a data frame, a function returning one, or `NULL`. The
  framework does not read it. The server body still reads its data
  through
  [`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md).
  Naming it here is what makes the dataset visible when the application
  is built, so it appears alongside every other dataset the application
  shows.

- metadata:

  A
  [`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md)
  record, or `NULL`. Describes the dataset named in `data` for the pages
  that list what an application uses.

## Value

An object of class `c("phs_custom", "phs_content")`.

## See also

[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md)

Other content:
[`phs_banner()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_banner.md),
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md),
[`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md),
[`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md),
[`phs_text_file()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text_file.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# A plot the framework has no descriptor for, with the server code
# that draws it
phs_custom(
  ui = shiny::plotOutput("custom_plot"),
  server = function(input, output, session) {
    output$custom_plot <- shiny::renderPlot(plot(1:10))
  }
)
} # }
```
