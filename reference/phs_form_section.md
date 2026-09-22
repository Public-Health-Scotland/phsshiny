# Form section (in development)

Visual grouping of related fields within a form. Renders as a fieldset
with a legend.

## Usage

``` r
phs_form_section(title, ..., description = NULL)
```

## Arguments

- title:

  Character. Section heading.

- ...:

  Form input descriptors within this section.

- description:

  Character or `NULL`. Section description.

## Value

A `phs_form_section` descriptor.

## Lifecycle

**Experimental.** Form rendering and client-side validation are stable.
The submission back-end (server-side validation, uploads, multi-step
state retention) is still under active development. Forms are suitable
for prototypes but not testing or production.

## See also

Other forms:
[`phs_action()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_action.md),
[`phs_form()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_form.md),
[`phs_form_actions()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_form_actions.md),
[`phs_form_step()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_form_step.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_form_section("Contact details",
  phs_input_text("email", "Email", rules = list(required = TRUE, email = TRUE)),
  phs_input_text("phone", "Phone"),
  description = "Who should we contact about this?"
)
} # }
```
