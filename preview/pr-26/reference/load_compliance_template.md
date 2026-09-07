# Load a compliance / about markdown template

Reads a markdown template, applies `{{placeholder}}` substitutions, and
splits it into a page title (the first `# Heading` line) and the
remaining body. The template's H1 is the editorial source of truth for
what the page is called - it lives in the markdown so a maintainer can
edit page wording in one place. The first `# Heading` line is consumed
as the title and stripped from the body to avoid a duplicate H1.

## Usage

``` r
load_compliance_template(
  path,
  substitutions = list(),
  fallback_title,
  fallback_body
)
```

## Arguments

- path:

  Character. Absolute path to a markdown template (typically from
  `system.file("templates", "x.md", package = "phsshiny")`).

- substitutions:

  Named list of `{{placeholder}}` replacements.

- fallback_title:

  Character. Used when the template is missing.

- fallback_body:

  Character. Used when the template is missing.

## Value

A list with `title` (character) and `body` (character).
