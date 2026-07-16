# Form Descriptors

Declarative form system for phsshiny. Forms follow the same descriptor
pattern as other content descriptors:
[`phs_form()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form.md)
creates an object that the framework materialises into Shiny UI and
server code.

Users declare *what* inputs they need and the form system handles *how*
with validation, state management, and submission plumbing
automatically.

## Submission modes

- **Declarative**: `on_submit = phs_action(...)` - no server code
  needed, the framework handles API calls, toasts, and navigation.

- **Callback**: `on_submit = function(values, action) { ... }` -
  provides full control for complex submission logic.

## Multi-step forms

When the component includes
[`phs_form_step()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form_step.md)
descriptors, the form renders as a multi-step wizard with step
indicator, next/previous navigation, and per-step validation.

## Lifecycle

**Experimental.** Form rendering and client-side validation are stable.
The submission back-end (server-side validation, uploads, multi-step
state retention) is still under active development. Forms are suitable
for prototypes but not testing or production.
