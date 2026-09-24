# Labels for each filter scope in a caption

Labels for each filter scope in a caption

## Usage

``` r
caption_scope_labels(content_page_count = 2L, component_noun = "card")
```

## Arguments

- content_page_count:

  Integer. Content pages in the app. With one page, "All pages" would
  mislead, so global filters read as "This page".

- component_noun:

  Character. "chart", "table" or "card".

## Value

Named character vector with `global`, `page`, `section` and `component`.
