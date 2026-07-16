# Declarative submission action (in development)

Describes what happens on form submission without writing server code.
The framework handles API calls, success/error feedback, and navigation.

## Usage

``` r
phs_action(
  api_call = NULL,
  on_success = NULL,
  on_error = NULL,
  navigate = NULL
)
```

## Arguments

- api_call:

  Named list or `NULL`. API call specification with `method` (e.g.,
  `"POST"`) and `endpoint` (e.g., `"/products"`). Form values are sent
  as the request body.

- on_success:

  Named list, function, or `NULL`. Success handler. As a list:
  `list(type = "toast", message = "Saved!")`.

- on_error:

  Named list, function, or `NULL`. Error handler. `"inline"` maps API
  validation errors to form fields.

- navigate:

  Character or `NULL`. Page or URL to navigate to after successful
  submission. Supports template variables: `"/products/\{id\}"` where
  `id` comes from the API response.

## Value

A `phs_action` descriptor.

## See also

Other forms:
[`phs_form()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form.md),
[`phs_form_actions()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_actions.md),
[`phs_form_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_section.md),
[`phs_form_step()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_step.md)

## Examples

``` r
if (FALSE) { # \dontrun{
phs_action(
  api_call = list(method = "POST", endpoint = "/products"),
  on_success = list(type = "toast", message = "Product registered!"),
  on_error = "inline",
  navigate = "/products/{id}"
)
} # }
```
