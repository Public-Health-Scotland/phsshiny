# Build the server function for a filter-aware data component

Factory that returns the `function(input, output, session)` server body
shared by every data-rendering component (`phs_kpi`, `phs_table`,
`phs_chart`). Each component used to inline the same five-step scaffold:

1.  Stash the page id on `session$userData` so
    [`phs_get_data()`](https://public-health-scotland.github.io/phsshiny/reference/phs_get_data.md)
    and
    [`get_active_filters()`](https://public-health-scotland.github.io/phsshiny/reference/get_active_filters.md)
    can find it from
    [`phs_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_custom.md)
    server bodies on the same page.

2.  Run the component's inline control-panel module (when present),
    which registers the panel's filter / switch reactives.

3.  Build a filtered-data reactive via
    `make_filtered_reactive(x$data, x$filters, context_comp)`.

4.  Wire a filter-caption `renderUI` when the component opts into any
    filters and supplies a `caption_id`.

5.  Run the type-specific render body (DT::renderDT,
    plotly::renderPlotly, shiny::renderText, ...).

Steps 1 - 4 are identical across the three callers. This factory owns
them, and the caller supplies step 5 via the `render_body` callback.

## Usage

``` r
build_data_component_server(
  x,
  component_id,
  context_comp,
  panel_result,
  caption_id = NULL,
  render_body
)
```

## Arguments

- x:

  The descriptor (`phs_kpi`, `phs_table`, `phs_chart`). Must carry
  `$data`, `$filters`, `$page_id` as relevant.

- component_id:

  Character. The bare component id (no namespace prefix) used to scope
  the inline panel module. Same id is passed to
  [`shiny::moduleServer()`](https://rdrr.io/pkg/shiny/man/moduleServer.html).

- context_comp:

  The materialise context list, augmented with `component_id` when an
  inline panel exists. Read keys: `page_id`, `filter_descriptors`.

- panel_result:

  The materialised inline control panel (a `list(ui, server)`), or
  `NULL` when no panel is attached.

- caption_id:

  Character or `NULL`. Bare output id for the filter-state caption
  block. Pass `NULL` to skip caption wiring (used by KPIs which don't
  render a caption).

- render_body:

  Function with signature
  `function(input, output, session, get_data, set_page_ctx)`. `get_data`
  is either a reactive returning the filtered data frame, or `NULL` when
  the descriptor has no `$data` (e.g. plot-only chart). `set_page_ctx`
  is a zero-arg helper the callback must invoke at the top of every
  reactive (e.g. renderPlot / renderText) so that
  [`get_switch_value()`](https://public-health-scotland.github.io/phsshiny/reference/get_switch_value.md)
  and
  [`phs_get_data()`](https://public-health-scotland.github.io/phsshiny/reference/phs_get_data.md)
  resolve to this component's own page.

## Value

A `function(input, output, session)` ready to attach to the materialised
result.
