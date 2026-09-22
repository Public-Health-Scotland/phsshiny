# Tutorial - create a component

This tutorial is for people interested in developing or extending
phsshiny, not for app producers. It walks through adding a new content
descriptor, describing the descriptor pattern, the
[`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
generic, styling, and tests, and how they fit together. Read
[`vignette("architecture")`](https://code.publichealthscotland.scot/phsshiny/articles/architecture.md)
first for the layers this builds on.

The worked example is a small `phs_widget` that shows a title and a
value. The same six steps apply to any new descriptor.

## 1 - define the constructor

A descriptor is an inert S3 object. The constructor validates its inputs
and returns a classed list. Validating at construction time means any
app producer mistakes are surfaced as a clear error when they build the
app, rather than as broken UI at render time.

Add to `R/phs_content.R`:

``` r
#' Create a PHS widget
#'
#' @param title Character. Widget title.
#' @param value Numeric. Widget value.
#' @param id Character or NULL. Custom id.
#' @return A `phs_widget` descriptor.
#' @export
phs_widget <- function(title, value, id = NULL) {
  # Validate inputs
  validate_string(title, "title")
  validate_numeric(value, "value")

  # Ids are assigned at materialise time from the descriptor's position,
  # so the constructor only stores an explicit one when given.

  structure(
    list(
      title = title,
      value = value,
      id = id
    ),
    class = c("phs_widget", "phs_content")
  )
}
```

## 2 - add a print method

Descriptors are plain data, so a
[`print()`](https://rdrr.io/r/base/print.html) method lets a developer
or app producer inspect one in the console without starting a Shiny
session. This is how you confirm a descriptor holds what you expect
before materialising it.

``` r
#' @export
print.phs_widget <- function(x, ...) {
  cat("<phs_widget>\n")
  cat("  Title:", x$title, "\n")
  cat("  Value:", x$value, "\n")
  invisible(x)
}
```

## 3 - add the materialise method

[`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
is the generic that turns a descriptor into Shiny UI and server. Pick
the file by the descriptor’s role:

- A leaf renderer (a single self-contained widget, like `phs_widget`)
  goes in `R/materialise_components.R`.
- A structural arranger (one that iterates children via
  [`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
  and glues the results, like `phs_section`) goes in
  `R/materialise_layout.R`.
- A change to the generic itself, the `default` error path, or
  `phs_custom` goes in `R/materialise.R`.

In this case, we have a static `phs_widget`, so add to
`R/materialise_components.R`:

``` r
#' @rdname materialise
#' @keywords internal
materialise.phs_widget <- function(x, ns = shiny::NS(NULL),
                                   context = list(), ...) {
  # Build the UI
  ui <- htmltools::tags$div(
    class = "phs-widget",
    role = "group",
    `aria-label` = paste("Widget:", x$title),
    htmltools::tags$div(class = "phs-widget-title", x$title),
    htmltools::tags$div(class = "phs-widget-value", x$value)
  )

  # No server logic needed for static widgets. Every materialise method
  # returns through materialised(), which defines the result shape.
  materialised(ui, server = NULL)
}
```

The `role` and `aria-label` are not optional polish. phsshiny targets
WCAG 2.2 AA as a baseline, so every component must be announced
correctly to assistive technology. Building this into the materialiser
is what keeps that true across every app.

## 4 - add SCSS styling

Style with CSS custom properties rather than hardcoded colours, where
possible. This means the component will inherit light and dark mode and
future updates to the core design tokens. Find out more in
[`vignette("design-tokens")`](https://code.publichealthscotland.scot/phsshiny/articles/design-tokens.md).

Create `inst/sass/components/_widget.scss`:

``` scss
.phs-widget {
  padding: map-get($phs-spacing-scale, 4);

  .phs-widget-title {
    color: var(--phs-color-text-heading);
    font-family: var(--phs-font-family-heading);
  }

  .phs-widget-value {
    color: var(--phs-color-primary);
    font-size: var(--phs-kpi-value-size);
  }
}
```

Add the import to `inst/sass/phs-components.scss`:

``` scss
@import 'components/widget';
```

## 5 - write tests

Cover the three things every descriptor must get right: it constructs,
it rejects bad input, and it materialises to a valid UI and server pair.

Add `tests/testthat/test-phs_widget.R`:

``` r
test_that("phs_widget creates valid descriptor", {
  w <- phs_widget("Test", 42)
  expect_s3_class(w, "phs_widget")
  expect_s3_class(w, "phs_content")
  expect_equal(w$title, "Test")
  expect_equal(w$value, 42)
})

test_that("phs_widget validates inputs", {
  expect_error(phs_widget(123, 42)) # title must be string
  expect_error(phs_widget("Test", "x")) # value must be numeric
})

test_that("phs_widget materialises", {
  w <- phs_widget("Test", 42)
  result <- materialise(w)
  expect_type(result, "list")
  expect_named(result, c("ui", "server"))
  expect_s3_class(result$ui, "shiny.tag")
})
```

## 6 - update documentation

1.  Run `devtools::document()` to update NAMESPACE and the help files.
2.  Add the new function to `_pkgdown.yml` in the appropriate reference
    section.
3.  Add it to the content descriptors article.

## Checklist

- Input validation using internal validators
- ARIA attributes for accessibility
- CSS classes with the `phs-` prefix
- CSS custom properties, not hardcoded colours
- Light and dark mode tested
- [`print()`](https://rdrr.io/r/base/print.html) method
- Unit tests for creation, validation, and materialisation
- roxygen2 documentation with `@export`
