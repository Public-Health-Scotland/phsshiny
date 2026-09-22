# Generate a Form Field ID from a Label

Converts a human-readable label into a snake_case ID suitable for use as
a Shiny input ID. Used by control input constructors when the user omits
the `id` parameter. IDs are framework plumbing, not content, so they
auto-generate by default. App producers only need to set `id` explicitly
when they want to address the control programmatically (e.g. cross-page
reads via `phs_get_switch_value(id, page_id = ...)`).

## Usage

``` r
generate_form_id(label)
```

## Arguments

- label:

  Character. The field label to slugify.

## Value

Character string. A snake_case ID (e.g., `"product_title"`). Returns a
non-empty fallback (`"input"`) if the slugified label is empty so
downstream \`paste0(prefix, id)\` keys never collide on the empty
string.

## Examples

``` r
if (FALSE) { # \dontrun{
generate_form_id("Product Title")
# "product_title"

generate_form_id("Contact Email Address")
# "contact_email_address"
} # }
```
