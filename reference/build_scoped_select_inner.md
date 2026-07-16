# Build the inner `.phs-scoped-select` compound (level + value)

Constructs the level + value compound used by
[`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md)
and
[`phs_input_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select_scoped.md).
Renders a `<fieldset>` wrapping two horizontally-connected tree-select
controls with an arrow connector between them, plus an ARIA live region
the server updates when the value choices change.

## Usage

``` r
build_scoped_select_inner(x, ns, label_id)
```

## Arguments

- x:

  A scoped-select descriptor carrying `id`, `label`, `level_choices`,
  `selected_level`, `selected_value`, `all_label`, `top_level`,
  `multiple`, `search`, `level_label`, `value_label`.

- ns:

  Namespace function.

- label_id:

  Id of the `<legend>` element.

## Value

An htmltools `<fieldset>` containing the full compound.
