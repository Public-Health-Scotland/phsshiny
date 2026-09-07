# PHS page-level header renderers (internal)

Per-page header rendering. Each page owns its own header, emitted as a
`<header>` sibling of `<main>` inside the page's
[`bslib::nav_panel()`](https://rstudio.github.io/bslib/reference/nav-items.html)
content.

## Details

The home page renders the full publication header (eyebrow, display H1,
subtype badge, lede, meta-strip). Content pages render nothing extra
above `<main>` - each page's H1 lives inside `<main>`.
