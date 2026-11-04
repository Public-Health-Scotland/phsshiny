# Resolve a Filter / Switch ID from `id` + `label`

Centralised resolver used by every control (e.g. filter / switch)
constructor. Returns the explicit id if the caller provided one,
otherwise slugifies the label. Validates the result so downstream can
trust that an id exists and is well-formed.

Uniqueness across sibling controls is checked separately at materialise
time inside `materialise.phs_control_panel`.

## Usage

``` r
resolve_descriptor_id(id, label, arg_name = "id")
```

## Arguments

- id:

  Character or `NULL`. The user-provided id.

- label:

  Character. The user-provided label (required even when id is supplied,
  so we can produce a useful error message).

- arg_name:

  Character. Display name of the caller's id parameter for error
  messages (defaults to `"id"`).

## Value

Character. A valid, non-empty id.
