# Create a form descriptor (in development)

Defines a form container with inputs, validation, and submission
handling. Forms are content-level descriptors that can be placed inside
[`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md)
or
[`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md).

## Usage

``` r
phs_form(
  id,
  ...,
  on_submit = NULL,
  validation = NULL,
  auto_save = FALSE,
  title = NULL,
  description = NULL,
  success_title = "Submission complete",
  success_message = "Your form has been submitted successfully."
)
```

## Arguments

- id:

  Character. Unique form identifier.

- ...:

  Form children: `phs_input` descriptors,
  [`phs_form_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_section.md),
  [`phs_form_step()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_step.md),
  or
  [`phs_form_actions()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_actions.md).

- on_submit:

  Function or `phs_action` descriptor. Submission handler. Function
  signature: `function(values, action)` where `values` is a named list
  and `action` is the button ID. Alternatively, use
  [`phs_action()`](https://public-health-scotland.github.io/phsshiny/reference/phs_action.md)
  for declarative submission.

- validation:

  List of functions or `NULL`. Cross-field validation rules. Each
  function receives `all_values` and returns `NULL` (valid) or a named
  list of errors (`field_id -> message`).

- auto_save:

  Logical. Enable auto-save of form state? Default: `FALSE`.

- title:

  Character or `NULL`. Form heading.

- description:

  Character or `NULL`. Form description.

- success_title:

  Character or `NULL`. Heading shown in the success view after a
  successful submission. Default: `"Submission complete"`.

- success_message:

  Character or `NULL`. Body text shown in the success view. Default:
  `"Your form has been submitted successfully."`.

## Value

An object of class `c("phs_form", "phs_content")`.

## Lifecycle

**Experimental.** Form rendering and client-side validation are stable.
The submission back-end (server-side validation, uploads, multi-step
state retention) is still under active development. Forms are suitable
for prototypes but not testing or production.

## See also

Other forms:
[`phs_action()`](https://public-health-scotland.github.io/phsshiny/reference/phs_action.md),
[`phs_form_actions()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_actions.md),
[`phs_form_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_section.md),
[`phs_form_step()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_step.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Simple form with callback submission
phs_form(
  id = "register",
  phs_input_text("Product Title",
    rules = list(required(), max_length(200))
  ),
  phs_input_select("Product Type",
    choices = c("Dashboard", "Report", "API")
  ),
  phs_input_textarea("Description",
    rules = list(required(), max_length(500))
  ),
  phs_form_actions(submit = "Register"),
  on_submit = function(values, action) {
    api$post("/products", body = values)
  }
)

# Dynamic field value (function called on form load)
phs_form(
  id = "edit",
  phs_input_text("Title",
    value = function(session) get_product_title(session)
  ),
  on_submit = function(values, action) {
    ...
  }
)

# Multi-step form
phs_form(
  id = "register",
  phs_form_step(
    "Type",
    phs_input_select("Product Type",
      choices = c("Dashboard", "Report")
    )
  ),
  phs_form_step(
    "Details",
    phs_input_text("Title", rules = list(required())),
    phs_input_textarea("Description")
  ),
  on_submit = function(values, action) {
    ...
  }
)
} # }
```
