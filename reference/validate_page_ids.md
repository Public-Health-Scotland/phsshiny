# Validate Page IDs for Uniqueness and Reserved Name Conflicts

Checks all page IDs in the materialised page results for two problems
that would break URL-based routing:

1.  \*\*Duplicate IDs\*\* - two pages share the same ID and therefore
    the same URL. Only the first page in the list will be reachable via
    direct link or the browser Back button.

2.  \*\*Reserved ID conflicts\*\* - a user-defined page uses an ID that
    is reserved for an auto-generated compliance or system page (e.g.
    `"about-data"`, `"accessibility"`, `"privacy"`). The compliance page
    will silently shadow the user page or vice-versa.

IDs are not known until after
[`materialise()`](https://public-health-scotland.github.io/phsshiny/reference/materialise.md)
has run because auto-generated IDs are derived from page titles during
materialisation. Call this function immediately after materialising
content pages, before assembling the UI.

## Usage

``` r
validate_page_ids(page_results)
```

## Arguments

- page_results:

  List. The output of `lapply(content_pages, materialise)`. Each element
  must have a `$page_id` field and optionally a `$child_pages` list for
  topic pages.

## Value

Invisibly returns the character vector of all collected page IDs. Called
for its side-effect (stopping on conflict).
