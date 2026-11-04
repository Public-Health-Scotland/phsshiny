# Remove anything from an HTML fragment that could run as script

Parses `html` and walks every element. An element on
`.md_removed_elements` (such as `script`, `style` or `iframe`) is
deleted along with everything inside it, because its contents are the
danger. An element not on `.md_allowed_elements` is unwrapped: it is
removed but its children are kept in its place. On every element that
survives, an attribute is dropped unless it is on
`.md_allowed_attributes`, and an `href` or `src` is additionally checked
with
[`safe_href()`](https://code.publichealthscotland.scot/phsshiny/reference/safe_href.md)
so a `javascript:` or `data:` address cannot slip through.

## Usage

``` r
sanitise_html_fragment(html)
```

## Arguments

- html:

  Character scalar of HTML.

## Value

Character scalar of sanitised HTML.
