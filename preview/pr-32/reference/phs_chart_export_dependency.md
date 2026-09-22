# htmlDependency for the browser chart export

Provides the script behind the plotly "Export image" button. Uses event
delegation on `[data-phs-plotly-export]`, so the script is loaded once
however many plotly charts an app holds.

## Usage

``` r
phs_chart_export_dependency()
```

## Value

An
[`htmltools::htmlDependency`](https://rstudio.github.io/htmltools/reference/htmlDependency.html).
