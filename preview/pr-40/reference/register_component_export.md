# Register a table or chart with the download dialog

Called by
[`build_data_component_server()`](https://code.publichealthscotland.scot/phsshiny/reference/build_data_component_server.md).
Records the component and registers the download handler behind its
hidden link. The handler serves whichever file the prepare step last
wrote.

## Usage

``` r
register_component_export(
  x,
  kind,
  component_id,
  context_comp,
  get_data,
  get_outcomes,
  set_page_ctx,
  input,
  output,
  session
)
```
