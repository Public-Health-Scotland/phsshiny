# Form action buttons (in development)

Defines the action button bar at the bottom of a form. At minimum,
includes a submit button. Optionally includes cancel and reset buttons.

## Usage

``` r
phs_form_actions(
  submit = TRUE,
  reset = NULL,
  submit_icon = NULL,
  align = "right"
)
```

## Arguments

- submit:

  Character or logical. Submit button label. `TRUE` (default) uses
  `"Submit"`, a character string sets a custom label.

- reset:

  Character, logical, or `NULL`. Reset button label. `NULL` (default)
  hides the button, `TRUE` uses `"Clear form"`, a character string sets
  a custom label.

- submit_icon:

  Character or `NULL`. A bsicons icon name for the submit button.

- align:

  Character. Button alignment: `"left"`, `"right"`, or `"center"`.
  Default: `"right"`.

## Value

A `phs_form_actions` descriptor.

## Lifecycle

**Experimental.** Form rendering and client-side validation are stable.
The submission back-end (server-side validation, uploads, multi-step
state retention) is still under active development. Forms are suitable
for prototypes but not testing or production.

## See also

Other forms:
[`phs_action()`](https://public-health-scotland.github.io/phsshiny/reference/phs_action.md),
[`phs_form()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form.md),
[`phs_form_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_section.md),
[`phs_form_step()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_step.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Default submit button
phs_form_actions()

# Custom labels
phs_form_actions(
  submit = "Register Product",
  reset = "Clear Form",
  submit_icon = "send",
  align = "right"
)
} # }
```
