# Internal PHS Footer

Creates the standard PHS footer with app version, compliance links,
social media icons, OGL license information, and copyright notice. The
footer structure matches PHS design standards with three rows:

1.  App name/version (left) and compliance links (right)

2.  PHS website link (left) and social media icons (right)

3.  OGL logo/license (left) and copyright (right)

This is an internal component used by app template builders.

## Usage

``` r
phs_footer_internal(metadata = list(), config = NULL, custom_content = list())
```

## Arguments

- metadata:

  Named list. Application metadata with optional keys:

  title

  :   Character. Application title.

  version

  :   Character. Application version number.

  contact

  :   List with `name` and/or `email`.

- config:

  List or `NULL`. Configuration to read compliance settings from. If
  `NULL`, uses
  [`phs_config()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config.md).

- custom_content:

  List or `NULL`. Optional custom content to append or replace default
  content. Can include:

  compliance_links

  :   List of additional compliance links.

  social_media

  :   Named list of social media URLs to override defaults.

## Value

An `htmltools::tags$footer` element.
