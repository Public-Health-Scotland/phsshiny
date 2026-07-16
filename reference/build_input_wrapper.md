# Build the standard accessible wrapper for a core input

Produces the label + help text + input + error container stack used by
every core input. Label is linked to the input via `for` / `id`; help
text and error container are wired via `aria-describedby`.

The inner Shiny input control is rendered by the caller and passed as
`inner`. The wrapper is deliberately input-type agnostic: any control
that accepts an `id` and is labelled externally will work.

## Usage

``` r
build_input_wrapper(
  descriptor,
  ns,
  inner,
  slot_classes = NULL,
  described_extra = NULL
)
```

## Arguments

- descriptor:

  A `phs_input_*` descriptor.

- ns:

  Namespace function (typically `form_ns`/`panel_ns` producing fully
  qualified HTML ids).

- inner:

  The rendered input control (an htmltools tag).

- slot_classes:

  Character vector. Additional classes appended to the outer wrapper.
  Default: `NULL`.

- described_extra:

  Character vector of extra ids to include in `aria-describedby`.
  Default: `NULL`.

## Value

An htmltools `<div>` tag.
