# Deterministic Content ID Generation

Generates unique, deterministic HTML IDs for content elements based on
their position in the page hierarchy. This ensures stable IDs without
requiring app producers to provide them manually.

## Usage

``` r
generate_content_id(
  page_index,
  section_index = NULL,
  type = "item",
  item_index = 1L
)
```

## Arguments

- page_index:

  Integer. 1-based position of the page in the app.

- section_index:

  Integer or `NULL`. 1-based position of the section within the page.

- type:

  Character. Content type identifier (e.g., `"kpi"`, `"table"`,
  `"chart"`, `"text"`, `"custom"`). Default: `"item"`.

- item_index:

  Integer. 1-based position of the item within its parent section.
  Default: 1.

## Value

Character string. A valid HTML ID (e.g., `"pg1-sec2-table1"`).

## Examples

``` r
if (FALSE) { # \dontrun{
generate_content_id(1, 2, "table", 1)
# "pg1-sec2-table1"

generate_content_id(3, NULL, "kpi", 2)
# "pg3-kpi2"
} # }
```
