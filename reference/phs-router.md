# Router URL Hash Sync

Provides URL hash-based routing for PHS apps. When users navigate
between pages, the browser URL updates to reflect the current page
(e.g., \`#/vaccination-uptake\`). The home page uses \`/#\` (bare hash,
no path segment). Users can bookmark or share URLs that link directly to
a specific page. Browser back/forward navigation is also supported.

This is automatically included in all PHS apps built via
[`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md)
or
[`phs_data_explorer()`](https://public-health-scotland.github.io/phsshiny/reference/phs_data_explorer.md).
