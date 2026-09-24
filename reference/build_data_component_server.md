# Build the server function for a filter-aware data component

Factory that returns the `function(input, output, session)` server body
shared by every data-rendering component (`phs_kpi`, `phs_table`,
`phs_chart`). It runs the same five steps for each one:

1.  Stash the page id on `session$userData` so
    [`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md)
    and
    [`phs_get_active_filters()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_active_filters.md)
    can find it from
    [`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
    server bodies on the same page.

2.  Run the component's inline control-panel module (when present),
    which registers the panel's filter / switch reactives.

3.  Build one filtered-data-and-outcomes bundle via
    `make_filtered_bundle(x$data, x$filters, context_comp)`, then split
    it into a data reactive and an outcomes reactive so the render body
    and the caption are guaranteed to agree.

4.  Wire a filter-caption `renderUI` whenever the caller supplies a
    `caption_id`. The caption is an ordinary suspend-when-hidden output.
    It depends on the same bundle the renderer does, so a hidden page's
    data components (and their captions) simply do not recompute until
    shown.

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
  caption_builder = build_component_filter_caption,
  export_kind = NULL,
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
  block. Pass it exactly when the UI holds that slot, and `NULL`
  otherwise. A slot with no value would keep its card marked busy, so
  every id passed here is always rendered.

- caption_builder:

  Function building the caption reactive, with the signature of
  [`build_component_filter_caption()`](https://code.publichealthscotland.scot/phsshiny/reference/build_component_filter_caption.md).
  A KPI passes
  [`build_kpi_filter_caption()`](https://code.publichealthscotland.scot/phsshiny/reference/build_kpi_filter_caption.md)
  so its caption fits the bounded slot on the card. Both read the same
  outcome record through the same label lookup, so the wording cannot
  diverge.

- export_kind:

  `"chart"`, `"table"` or `NULL`. When set and the descriptor has
  `download = TRUE`, the component is registered with the download
  dialog (see `R/utils_export.R`).

- render_body:

  Function with signature
  `function(input, output, session, get_data, set_page_ctx)`. `get_data`
  is either a reactive returning the filtered data frame, or `NULL` when
  the descriptor has no `$data` (e.g. plot-only chart). `set_page_ctx`
  is a zero-arg helper the callback must invoke at the top of every
  reactive (e.g. renderPlot / renderText) so that
  [`phs_get_switch_value()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_switch_value.md)
  and
  [`phs_get_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_data.md)
  resolve to this component's own page.

## Value

A `function(input, output, session)` ready to attach to the materialised
result.
