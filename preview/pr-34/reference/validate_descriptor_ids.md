# Validate descriptor-id uniqueness within a panel scope

Called by materialisers, e.g. `materialise.phs_control_panel` to catch
explicit-id collisions early, before the duplicates produce
silently-overwritten `session$userData` reactives. Auto-generated ids
occasionally collide too (two filters with identical labels); the same
error catches those.

## Usage

``` r
validate_descriptor_ids(descriptors, scope_label = "control panel")
```

## Arguments

- descriptors:

  A list of control input descriptors, each with an `$id` field.

- scope_label:

  Character. Human-readable scope name for the error message ("control
  panel", "form", ...).

## Value

Invisibly the input list (when valid). Errors with a list of the
colliding ids otherwise.
