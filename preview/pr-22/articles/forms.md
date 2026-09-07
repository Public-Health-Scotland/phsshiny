# Forms and user input

> **Status: Experimental**

> Form rendering and client-side validation are stable - they share the
> input wrappers and validation rules used by the filter system, so
> per-field UI affordances behave reliably. The submission back-end
> (server-side validation pipelines, persistence, file uploads,
> multi-step state retention) is still under active development. Forms
> are suitable for prototypes but treat as a preview that may change
> before the first stable release. The rest of this vignette documents
> the current behaviour as accurately as possible.

This is an app producer feature, but is provisional. The functions work,
but are being reworked, so they are currently held back from the
function reference. Treat this article as a preview.

## Overview

The phsshiny form system lets you build validated, accessible forms
using the same declarative descriptor pattern as the rest of the
package. You describe *what* fields to show, and the framework handles
rendering, validation, error display, and handling the back-end
submission “plumbing”.

Key features:

- **Various input types** including select lists, dates, and text
- **Validation** with real-time client-side feedback
- **Multi-step forms** with progress tracking
- **Accessibility** built in (ARIA labels, error announcements, keyboard
  navigation)
- **Date helpers** for month-year and quarter selectors

## Quick start

A minimal form with three fields and a submit handler:

``` r
phs_page(
  "Feedback",
  phs_section(
    "Share Your Feedback",
    phs_form(
      id = "feedback",
      phs_input_text("Your Name"),
      phs_input_select("Rating", choices = 1:5),
      phs_input_textarea("Comments",
        rules = list(required = TRUE, max_length = 500)
      ),
      on_submit = function(values, action) {
        message("Received: ", values$your_name)
        # user confirmation, e.g. toast
      }
    )
  )
)
```

It’s worth noting that:

- **`ID` is optional** — they’re auto-generated from the label (e.g.,
  “Your Name” becomes `your_name`)
- **[`phs_form_actions()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_form_actions.md)
  is auto-injected** when omitted (adding a ‘Submit’ button)
- **The `label` is the first argument** for all inputs, keeping the
  structure clean

## Input types

### Text input

Single-line text with optional placeholder, rules, and help text.

``` r
phs_input_text("Product title",
  placeholder = "e.g., Monthly activity dashboard",
  rules = list(required = TRUE, max_length = 200),
  help_text = "The display name for your product"
)
```

### Textarea input

Multi-line text. The `max_length` rule adds an automatic character
counter.

``` r
phs_input_textarea("Description",
  rows = 4,
  rules = list(required = TRUE, max_length = 500),
  help_text = "A brief description (max 500 characters)"
)
```

### Select input

A drop-down component with single or multiple selection options.

``` r
# Single select
phs_input_select("Product type",
  choices = c("Dashboard", "Report", "API", "Package"),
  rules = list(required = TRUE)
)

# Multi-select
phs_input_select("Categories",
  choices = c("Clinical", "Finance", "Performance", "Workforce"),
  multiple = TRUE
)
```

### Number input

Numeric input with min, max, and step constraints.

``` r
phs_input_number("Priority score",
  value = 5, min = 1, max = 10, step = 1,
  help_text = "1 = lowest, 10 = highest"
)
```

### Date input

Standard date picker.

``` r
phs_input_date("Launch date",
  min = Sys.Date(),
  max = Sys.Date() + 365
)
```

### Checkbox input

Single check box (boolean toggle).

``` r
phs_input_checkbox("Publicly accessible", value = FALSE)
```

### Hierarchical select

For hierarchical choices, there is the dedicated
[`phs_input_select_tree()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_tree.md)
constructor — it makes the intent explicit and exposes tree-only
parameters like `expand_level`, `max_select`, and `multi_level`.

``` r
phs_input_select_tree("Health topic",
  choices = list(
    "Primary care" = list(
      "General Practice" = list(
        "Chronic disease",
        "Mental health",
        "Paediatrics"
      ),
      "Pharmacy" = list(
        "Medication management",
        "Preventative screening"
      )
    ),
    "Secondary care" = list(
      "Cardiology",
      "Emergency medicine"
    )
  ),
  search = TRUE,
  expand_level = 1
)
```

For very large choice lists where users know what they’re searching for,
use
[`phs_input_select_search()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_input_select_search.md)
instead — it forces type-ahead search on and (with grouped choices)
surfaces the group label as a result suffix.

The `choices` nested list supports three element types:

- **Named list**: branch node (e.g., `"Primary care" = list(...)`)
- **Named string**: leaf with custom value (e.g.,
  `"Anxiety" = "anxiety_code"`)
- **Unnamed string**: leaf where label = value (e.g., `"Cardiology"`)

Checking a parent checks all children. The input value sent to Shiny
contains only the selected **leaf** values.

### Composite input

Groups related fields into a visual unit with a shared label.

``` r
phs_composite_input("Address",
  phs_input_text("Street"),
  phs_input_text("City"),
  phs_input_text("Postcode", rules = list(required = TRUE)),
  layout = "columns",
  columns = 3
)
```

## Validation rules

Rules are declared per field as a named list on `rules`. Each name is a
rule and each value is its setting. Rules are checked in the browser for
instant feedback and again on the server, which is the authoritative
check.

``` r
phs_input_text("Postcode", rules = list(required = TRUE, min_length = 5))
```

### Available rules

This is the complete set. Any other name is an error that names the rule
and lists the valid set, so there is nothing to guess at.

| Rule         | Value              | Checked in browser | Default message               |
|--------------|--------------------|--------------------|-------------------------------|
| `required`   | `TRUE` or `FALSE`  | yes                | This field is required        |
| `min_length` | whole number       | yes                | Must be at least n characters |
| `max_length` | whole number       | yes                | Must be at most n characters  |
| `pattern`    | regular expression | yes                | Invalid format                |
| `email`      | `TRUE` or `FALSE`  | yes                | Must be a valid email address |
| `url`        | `TRUE` or `FALSE`  | yes                | Must be a valid URL           |
| `min_value`  | number             | yes                | Must be at least n            |
| `max_value`  | number             | yes                | Must be at most n             |
| `custom`     | function           | no, server only    | supplied by the function      |

Setting a `TRUE` or `FALSE` rule to `FALSE` removes it, so a rule can be
switched off without restructuring the list.

``` r
phs_input_text("Name", rules = list(required = TRUE, max_length = 100))

phs_input_number("Age", rules = list(min_value = 0, max_value = 120))
```

### Custom messages

The short form above uses the default message. To set your own, give the
rule a list with `message`, and `value` where the rule needs one.

``` r
phs_input_text(
  "Postcode",
  rules = list(
    required = list(message = "Enter a postcode"),
    pattern  = list(value = "^[A-Z]{1,2}[0-9]", message = "Not a postcode")
  )
)
```

Short and long forms mix freely in the same list.

### Conditional rules

Any rule accepts `when`, a function receiving the named list of all form
values. The rule applies only when it returns `TRUE`.

``` r
phs_input_text(
  "External URL",
  rules = list(
    required = list(
      when = function(all_values) all_values$type == "external"
    ),
    url = TRUE
  )
)
```

A rule carrying `when` is checked on the server only. This is because
the browser does not hold the other field values at the time of the
checks.

### Per-field custom rules

`custom` takes a function of `value` and `all_values`. Return `NULL`
when the value is acceptable, or the message to show.

``` r
phs_input_text(
  "Title",
  rules = list(
    custom = function(value, all_values) {
      if (nchar(value) > 0 && !grepl("^[A-Z]", value)) {
        "Must start with a capital letter"
      }
    }
  )
)
```

Rules are checked in the order written and the first failure is the
message shown, so putting `required` first gives the clearest message
for an empty field.

### Cross-field validation

For cross-field or complex validation, pass functions to the form’s
`validation` parameter:

``` r
phs_form(
  id = "dates",
  phs_input_date("Start date", rules = list(required = TRUE)),
  phs_input_date("End date", rules = list(required = TRUE)),
  validation = list(
    function(all_values) {
      if (!is.null(all_values$start_date) &&
        !is.null(all_values$end_date) &&
        all_values$end_date < all_values$start_date) {
        list(end_date = "End date must be after start date")
      }
    }
  ),
  on_submit = function(values, action) {
    message("Date range: ", values$start_date, " to ", values$end_date)
  }
)
```

## Multi-step forms

Wrap fields in
[`phs_form_step()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_form_step.md)
to create a wizard-style form with a progress tracker.

``` r
phs_form(
  id = "register",
  title = "Register product",
  description = "Complete all steps to register.",
  phs_form_step(
    title = "Basic information",
    description = "Core details",
    phs_input_text("Title", rules = list(required = TRUE)),
    phs_input_select("Type", choices = c("Group A", "Group B")),
    phs_input_textarea("Description", rules = list(max_length = 500))
  ),
  phs_form_step(
    title = "Contact details",
    phs_input_text("Contact name", rules = list(required = TRUE)),
    phs_input_text("Email", rules = list(required = TRUE, email = TRUE))
  ),
  phs_form_step(
    title = "Options",
    phs_input_date("Date"),
    phs_input_checkbox("Confirm")
  ),
  phs_form_actions(
    submit = "Register",
    reset = TRUE,
    submit_icon = "send"
  ),
  on_submit = function(values, action) {
    # user confirmation, e.g. toast
  }
)
```

Multi-step behaviour:

- **Next** validates the current step before advancing
- **Previous** navigates back without validation
- **Submit** only appears on the final step
- Progress tracker markers are **clickable** for completed steps
- On mobile, step labels use screen-reader-only text with tooltip
  fall-back

## Form actions

Customise the submit and reset buttons:

``` r
# Defaults (just a Submit button)
phs_form_actions()

# Custom labels and reset
phs_form_actions(
  submit = "Send feedback",
  reset = "Clear all",
  submit_icon = "send",
  align = "right"
)
```

If you omit
[`phs_form_actions()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_form_actions.md)
from your form, a default submit button is auto-injected.

## Dynamic default values

Field values can be functions that resolve at runtime — useful for
pre-populating from session data or API calls:

``` r
phs_input_text("Username",
  value = function(session) {
    session$user # Posit Connect username
  }
)
```

The function receives the Shiny `session` and its return value is used
to update the input after the form renders.

## Date choice helpers

For month-year or quarter selectors, use the choice helper functions
with `phs_input_select`:

### Month-year picker

``` r
phs_input_select("Month",
  choices = phs_month_year_choices("2023-01", "2024-12"),
  rules = list(required = TRUE)
)

# Most recent first
phs_input_select("Period",
  choices = phs_month_year_choices("2020-01", reverse = TRUE)
)
```

Values are `"YYYY-MM"` format (e.g., `"2024-03"`) with human-readable
labels (e.g., “March 2024”).

### Quarter picker

``` r
# Calendar quarters (Jan-Mar = Q1)
phs_input_select("Quarter",
  choices = phs_quarter_choices("2023-Q1", "2024-Q4")
)

# Scottish financial year quarters (Apr-Jun = Q1)
phs_input_select("Financial Quarter",
  choices = phs_quarter_choices("2023-Q1", "2024-Q4", financial = TRUE)
)
```

Values are `"YYYY-QN"` format (e.g., `"2024-Q2"`). Labels include month
ranges (e.g., “2024 Q2 (Apr - Jun)”).

## Handling submission

The `on_submit` callback receives two arguments:

- `values`: A named list of all field values, keyed by field ID
- `action`: The action descriptor (from `phs_form_actions`)

``` r
on_submit <- function(values, action) {
  # Access individual fields
  title <- values$product_title
  desc <- values$description

  # Show feedback
  # user confirmation, e.g. toast
}
```
