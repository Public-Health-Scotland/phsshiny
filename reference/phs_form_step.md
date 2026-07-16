# Form step (in development)

Defines a step in a multi-step form wizard. Steps are shown one at a
time with a progress indicator. Fields in all steps are always present
in the DOM (just hidden) so values are preserved across steps.

## Usage

``` r
phs_form_step(title, ..., description = NULL, icon = NULL)
```

## Arguments

- title:

  Character. Step title shown in the progress indicator.

- ...:

  Form input descriptors within this step.

- description:

  Character or `NULL`. Step description.

- icon:

  Character or `NULL`. A bsicons icon name.

## Value

A `phs_form_step` descriptor.

## Lifecycle

**Experimental.** Form rendering and client-side validation are stable.
The submission back-end (server-side validation, uploads, multi-step
state retention) is still under active development. Forms are suitable
for prototypes but not testing or production.

## See also

Other forms:
[`phs_action()`](https://public-health-scotland.github.io/phsshiny/reference/phs_action.md),
[`phs_form()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form.md),
[`phs_form_actions()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_actions.md),
[`phs_form_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_section.md)
