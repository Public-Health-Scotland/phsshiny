# Render a dashboard-page header (delegates to phs_page_header_internal)

Dashboards reuse the page-header. Using the same renderer for both
`phs_page` and `phs_dashboard` meaning the eyebrow, H1, and subtype
badge all land in identical positions when the user navigates between
page-mode and dashboard-mode tabs. The brand identity lives at the
navbar/page boundary (a gradient bar in `_navbar.scss`).

## Usage

``` r
phs_dashboard_header_internal(context, page)
```

## Arguments

- context:

  Build context. Reads `app_title` (eyebrow) and `publication_subtype`
  (subtype badge dispatch).

- page:

  The materialised dashboard descriptor. Reads `title` and `subtitle`.

## Details

Kept as a named function (rather than calling `phs_page_header_internal`
directly from `materialise.phs_dashboard`) so future divergence - for
example, to support a dashboard-specific summary slot - has an obvious
extension point without touching the materialise method.
