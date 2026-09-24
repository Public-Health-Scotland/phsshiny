# Build multi-step form UI

Assembles the multi-step wizard layout with:

- Clickable progress tracker (step indicator bar)

- Step panels (all in DOM, visibility toggled by JS)

- Integrated navigation: Previous + Next on non-final steps, Previous +
  Submit on the final step

Non-step children like `phs_form_actions` are consumed for their
submit/reset configuration but not rendered separately.

## Usage

``` r
build_step_form_ui(child_uis, children, form_ns)
```
