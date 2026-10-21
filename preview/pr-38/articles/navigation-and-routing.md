# Navigation and routing

## Overview

phsshiny gives every app a bookmarkable, keyboard-friendly navigation
model with no setup. Pages become navbar tabs, topics become dropdowns,
and the URL stays in step with the active tab and the section a reader
is viewing. An application with more pages than the navbar row can hold
shows a menu button in place of the row, the same one a narrow screen
gets, and every page and topic sits in the menu it opens. Nothing about
a page changes, and its address is the same either way.

This article covers how pages are structured, how the table of contents
works, and how to move around an app from code.

## Pages, topics, and dashboards

Three functions build the navigation structure. They are covered in more
detail in
[`vignette("content-descriptors")`](https://code.publichealthscotland.scot/phsshiny/articles/content-descriptors.md),
introduced here for context:

- [`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
  is a standard page in the app with a tab in the navbar.
- [`phs_dashboard()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_dashboard.md)
  is a page designed to work better with multiple interactive components
  on a grid, also with a tab in the navbar.
- [`phs_topic()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_topic.md)
  is an optional group for related pages which collects the included
  pages inside a navbar dropdown.

``` r
pages <- list(
  phs_page("Summary", phs_section("Overview", phs_text("..."))),
  phs_topic("[Topic] activity",
    icon = "shield-plus",
    phs_page("[Group A]", phs_section(...)),
    phs_page("[Group B]", phs_section(...))
  ),
  phs_dashboard("At a glance", phs_section(...))
)
```

Each page has a stable id, auto-generated from its title when one isn’t
supplied. Topic children get a hierarchical id, for example
`vaccination-uptake__mmr`, and its route is `vaccination-uptake/mmr`.

## URL routing

Routing is hash-based, necessary to work on Posit Connect and anywhere
else without server configuration. The hash carries the page id and,
when a reader follows a table-of-contents link, an in-page section
anchor.

    /                              the home page
    #/summary                      a page by id
    #/topic-activity/group-a       a topic child page
    #/annual#methodology           a page scrolled to a section anchor

Switching tabs updates the URL, and loading a URL or using the browser
back and forward buttons restores the matching tab. Bookmarking a URL
with a section anchor reopens the page and scrolls to that section.
Opening a bookmarked address renders that page first, without showing
the home page on the way, and reads only that page’s data before the
first paint.

### Linking to another page from text

To link to another page from within text, pass
[`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md)
to
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md)
as one of its pieces. The pieces are joined exactly as written, so
include the spaces around the link. The result is an accessible in-app
link that switches to the target page without a full reload.

``` r
phs_text(
  "Definitions are on the ",
  phs_internal_link("about the data", target_id = "about-data"),
  " page."
)
```

The link is a piece of text, not a block of content, so it cannot be
passed directly to
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md)
or
[`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md).
Inside your own Shiny UI, for example within
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
you can use it like any other tag.

Links to other websites are ordinary Markdown links inside
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md),
such as `[PHS website](https://www.publichealthscotland.scot)`.

Where custom Shiny server code has been written, it’s possible to add in
routing with
[`phs_navigate()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate.md).

``` r
# Go to a page by id
phs_navigate("about-data")

# Go back to the previous history entry
phs_navigate_back()
```

Navigation targets a page by its id. Internally each page has two
identifiers: an id-safe `page_id` (used for the DOM, Shiny namespaces
and
[`bslib::nav_panel()`](https://rstudio.github.io/bslib/reference/nav-items.html))
and a URL route shown in the address bar. The framework maps between
them with a route registry, so the page id can stay free of characters
that are illegal in element ids while the URL keeps a readable
`#/topic/page` hierarchy. App authors only ever work with the page id
and the route is derived automatically.

## Page section links

A long page with several sections may want to opt into a table of
contents by passing `toc = TRUE` to
[`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md).
This links the section titles to a table of contents, and allows direct
navigation to the scroll-location within that page.

``` r
phs_page("Annual analysis",
  toc = TRUE,
  phs_section("Headline trends", phs_text("...")),
  phs_section("By health board", phs_text("...")),
  phs_section("By deprivation", phs_text("...")),
  phs_section("Methodology notes", phs_text("..."))
)
```

The table of contents:

- Lists every top-level
  [`phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_section.md)
  that has a title. Nested sub-sections are not included.
- Renders as a sticky left-column contents list from the `lg` breakpoint
  (992px) and up, and below that collapses to an “On this page” button
  disclosure above the main content. When the page also carries a filter
  sidebar, the contents list keeps its own column only from `xxl`
  (1400px) and stays a disclosure between 992px and 1399px, so it never
  crowds the sidebar.
- Highlights the section currently in view as the user scrolls.
- Follows the ARIA disclosure pattern, with a labelled toggle and
  keyboard support.

A page with filters — its own or inherited app-level globals — also gets
a sidebar on the right, so the full wide-screen layout reads contents
list, main content, filters, left to right. See
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md)
for the sidebar itself.

Dashboard-type pages do not render a table of contents. A dashboard
should be designed as a compact display and need as much of the screen
space as possible. If a dashboard is long enough that a table of
contents is useful, the page may need to be redesigned or split.

### How the table of contents and routing work together

Clicking a table-of-contents link scrolls to the section and updates the
URL to `#/page-id#section-id`, all in the browser with no server round
trip. The active link highlight, the scroll position, and the URL stay
in sync. Loading or sharing a URL that carries a section anchor reopens
the page and scrolls to that section once it has rendered.

``` mermaid
flowchart LR
  Click["click a TOC link"] --> Active["highlight the link"]
  Click --> Scroll["scroll to the section"]
  Click --> URL["update URL to #/page#section"]
  Scroll --> Obs["IntersectionObserver keeps the<br/>active link in sync while scrolling"]
```

## Accessibility

Navigation is built for keyboard and screen-reader use. The navbar
exposes proper roles and a “skip to main content” link, and the table of
contents uses the ARIA disclosure pattern with a visible focus ring.
Changing tab leaves focus where the reader put it, so the skip link is
the way into the new page’s content. See the accessibility notes in
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md)
and the project accessibility statement for the full picture.
