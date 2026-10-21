# Architecture and developer guide

## Overview

This guide explains the internal architecture of phsshiny for developers
who need to extend the framework, add new components, or understand how
the build system works. For using the package, see
[`vignette("phsshiny")`](https://code.publichealthscotland.scot/phsshiny/articles/phsshiny.md).

## Glossary

A few terms recur throughout this guide and the other developer-facing
vignettes. They are defined once here rather than re-explained at every
occurrence.

- **reactive** — a value that Shiny keeps up to date on its own. Read it
  inside a render function or an observer, and that code re-runs
  automatically whenever the reactive’s value changes, instead of you
  writing the update logic by hand. phsshiny stores filter and switch
  selections as reactives, so every table, chart, and KPI watching one
  updates as soon as the user changes it.
- **descriptor** — the plain R object produced by functions like
  [`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md)
  or
  [`phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page.md).
  It records what should appear on the page without any Shiny code
  running yet, and only becomes part of a working app once passed
  through materialise.
- **materialise** — both the step, and the name of the internal function
  ([`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)),
  that turns a descriptor into a real Shiny UI element and, where
  needed, its matching server logic. Every content type has its own
  materialise method, chosen by dispatch.
- **namespace** — the naming scope Shiny gives each page via
  [`shiny::NS()`](https://rdrr.io/pkg/shiny/man/NS.html), so that two
  pages can each have, say, an input called “board” without the two
  colliding as the same underlying Shiny id.
- **dispatch** — R’s mechanism, used here through S3 classes, for
  choosing which specific version of a function runs based on the class
  of the object passed to it. Calling
  [`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
  on a `phs_kpi` descriptor runs the KPI-specific method, on a
  `phs_table` descriptor the table-specific one, and so on, without the
  caller needing to say which.
- **hook** — a function Shiny runs automatically at a fixed point in an
  app’s life, without the app producer calling it directly. The
  `onStart` hook is one example, firing immediately before an app starts
  serving requests.
- **suspend** — Shiny pausing recalculation of an output the reader
  isn’t currently viewing (a hidden tab, for example), so the app avoids
  redoing work nobody can see. It resumes automatically once the output
  becomes visible again.
- **invalidation** — marking a cached result as out of date, so it is
  rebuilt from scratch next time it’s needed rather than reused.
  phsshiny caches built theme objects and calls
  [`phs_invalidate_theme_cache()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_invalidate_theme_cache.md)
  to invalidate that cache when the underlying SCSS tokens change and
  the cached version would otherwise go stale.
- **declaration** — a
  [`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
  object that names a dataset once and says where its rows come from,
  held by every component that shows that dataset rather than each
  component holding its own copy of the data. The app producer passes
  the declaration to
  [`phs_kpi()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_kpi.md),
  [`phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_table.md),
  [`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
  or
  [`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
  in place of a data frame, and components handed the same declaration
  share one read of the data and one filtered result per page per
  session.
- **origin** — where a declaration’s rows are read from: a data frame
  already in memory, a path to a file, a zero-argument function that
  returns a data frame, or a pin on a pins board via
  [`phs_pin_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_pin_source.md).
  Whichever origin a declaration names, its rows are read once for the
  whole application process and shared by every session, rather than
  read again each time a session opens the page.

## Four-layer architecture

phsshiny separates concerns into four layers:

    Layer 1: App templates         ← Entry points for app producer
        phs_app() 
          phs_publication()
            phs_accredited_official_stats()
            phs_official_stats(),
            phs_official_stats_in_dev()
          phs_data_explorer()
             ↓
    Layer 2: Content descriptors   ← Declarative "what to show"
        phs_page() / phs_dashboard() / phs_section()
        phs_kpi() / phs_table() / phs_chart() 
        phs_text() / phs_custom()
        phs_control_panel() / phs_filter_*() / phs_switch()
             ↓
    Layer 3: Materialisation       ← S3 generic converts descriptors to Shiny
        materialise() → list(ui, server)
             ↓
    Layer 4: Shiny Output          ← Bootstrap 5 + PHS theming
        bslib::page_navbar() + composed servers

- **Layer 1** is the app producer-facing API. App producers create
  content that is passed to an app template, avoiding the need to write
  Shiny code directly.
- **Layer 2** defines inert S3 objects. These can be created, inspected,
  printed, and tested without a running Shiny session.
- **Layer 3** is the bridge. The
  [`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
  S3 generic builds the descriptor class and returns
  `list(ui = ..., server = ...)`.
- **Layer 4** is the assembled Shiny application, a
  [`bslib::page_navbar()`](https://rstudio.github.io/bslib/reference/page_navbar.html)
  with composed server functions from all the materialised components.

## Content descriptor pattern

Every piece of content is represented as an S3 object with class
hierarchy `c("phs_{type}", "phs_content")`.

**Key files:** `R/phs_content.R` (most descriptors), `R/phs_dashboard.R`
(the dashboard primitive lives in its own file because the bento grid
adds enough rendering surface to warrant separation), `R/phs_filters.R`
(filter and switch descriptors).

``` r
# A descriptor is just a structured list
kpi <- phs_kpi(title = "Cases", value = 35000, trend = "+2.1%")

class(kpi)
#> [1] "phs_kpi"     "phs_content"

str(kpi)
#> List of 14
#>  $ data       : NULL
#>  $ column     : NULL
#>  $ calc       : NULL
#>  $ format     : chr "number"
#>  $ title      : chr "Cases"
#>  $ value      : num 35000
#>  $ trend      : chr "+2.1%"
#>  $ trend_val  : chr "neutral"
#>  ...
```

### Design principles

1.  **Descriptors are data** that describe what to show. They have no
    side effects, no Shiny dependencies, and no rendering logic.
2.  **Validation at creation time** for all inputs in the constructor
    using internal validators
    ([`validate_string()`](https://code.publichealthscotland.scot/phsshiny/reference/validate_string.md),
    [`validate_choice()`](https://code.publichealthscotland.scot/phsshiny/reference/validate_choice.md),
    etc.). Errors are caught early, as part of the build, not at render
    time.
3.  **Composable** from nesting descriptors — pages contain sections,
    sections contain content.
4.  **Printable** using a [`print()`](https://rdrr.io/r/base/print.html)
    method on every descriptor for inspection.

### Class hierarchy

    phs_content (base class)
    ├── phs_page         → Tab in navbar
    ├── phs_dashboard    → Grid sibling of phs_page (12-col CSS grid)
    ├── phs_topic        → Dropdown menu grouping pages or dashboards
    ├── phs_home_page    → Convenience wrapper for phs_page(id = "home")
    ├── phs_section      → Content group with layout control + grid width
    ├── phs_kpi          → Key performance indicator
    ├── phs_table        → Data table (DT)
    ├── phs_chart        → Visualisation (ggplot2 / plotly)
    ├── phs_text         → Markdown content
    └── phs_custom       → Escape hatch for custom Shiny UI / server

    phs_descriptor (non-content descriptors)
    ├── phs_control_panel              → Page-level filter / switch container
    └── phs_filter (base)
        ├── phs_filter_select          → Flat dropdown (visual grouping optional, search = TRUE for a search box)
        ├── phs_filter_select_tree     → Hierarchical tree-select
        ├── phs_filter_range           → Numeric min/max
        ├── phs_filter_range_date      → Date min/max
        └── phs_filter_custom          → Escape hatch (custom UI + filter_func)
    └── phs_switch                     → Display-mode toggle (segmented)

Filter materialisers register a typed slot via
[`register_slot()`](https://code.publichealthscotland.scot/phsshiny/reference/register_slot.md)
alongside their `session$userData` reactive. Framework code reads
through
[`read_selection()`](https://code.publichealthscotland.scot/phsshiny/reference/read_selection.md)
/
[`set_selection()`](https://code.publichealthscotland.scot/phsshiny/reference/set_selection.md)
/
[`on_selection_change()`](https://code.publichealthscotland.scot/phsshiny/reference/on_selection_change.md)
rather than the raw `session$userData` keys. This is the single point
where future drill-down and URL-state features will hook in. See
`R/phs_selection.R`.

See
[`vignette("content-descriptors")`](https://code.publichealthscotland.scot/phsshiny/articles/content-descriptors.md)
for more details.

## Materialisation system

The
[`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
S3 generic converts descriptors to Shiny UI and server.

``` r
# S3 dispatch
materialise(x, ns, context)

# Returns
list(
  ui = htmltools::tags$div(...),  # Shiny UI element
  server = function(input, output, session) { ... }  # or NULL
)
```

**Key files** (split by role to keep each file focused):

- `R/materialise.R`:
  - [`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
    S3 generic
  - `materialise.default` (the “unknown class” error path)
  - `materialise.phs_custom` (escape hatch)
- `R/materialise_layout.R` — structural arrangers:
  - `phs_section`
  - `phs_page`
  - `phs_topic`
  - `phs_control_panel`
- `R/materialise_components.R` — data components:
  - `phs_kpi`
  - `phs_table`
  - `phs_chart`
  - `phs_text`
- `R/materialise_components.R` — control-panel children:
  - `phs_filter_*`
  - `phs_switch`
- `R/materialise_form.R` — form-system materialisers:
  - `phs_form`
  - `phs_form_*`
- `R/materialise_inputs.R` — core input materialisers:
  - `phs_input_*`

### How it works

1.  [`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
    calls
    [`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
    on each page descriptor.
2.  [`materialise.phs_page()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
    iterates over children and calls
    [`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
    recursively.
3.  [`materialise.phs_section()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
    arranges child results using the chosen layout (`rows`, `columns`,
    `grid`).
4.  Leaf methods (`materialise.phs_kpi()`,
    [`materialise.phs_table()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md),
    etc.) produce the final UI + server.

``` mermaid
flowchart TB
  M["materialise(x, ns, context)"]
  M --> Lay["Layout methods<br/>phs_page / phs_section / phs_topic"]
  M --> Leaf["Leaf methods<br/>phs_kpi / phs_table / phs_chart / phs_text"]
  Lay -. "recurse into children" .-> M
  Leaf --> R["list(ui, server)"]
```

### Context object

The `context` parameter carries positional metadata through the
recursion:

``` r
context <- list(
  page_index = 1L,     # Which page (for ID generation)
  section_index = 2L,  # Which section within the page
  item_index = 3L,     # Which item within the section
  config = list(...)   # App configuration
)
```

### Context narrows, never rebuilds

`materialise.phs_page` and `materialise.phs_dashboard` sit at the
boundary between the app-level context and a page’s children. Both build
the child context with `utils::modifyList(context, list(...))` rather
than constructing a fresh list:

``` r
# In materialise.phs_page / materialise.phs_dashboard:
child_context <- utils::modifyList(context, list(
  section_index = i,
  item_index    = 1L,
  page_id       = page_id,
  # ... page-specific overrides
))
materialise(x$children[[i]], ns = page_ns, context = child_context)
```

[`modifyList()`](https://rdrr.io/r/utils/modifyList.html) overrides the
page-specific keys (`section_index`, `page_id`, and so on) while
preserving every field the app set further up the tree — `app_meta`,
`current_data_release`, `global_controls`, `publication_subtype`,
`home_page_id`. Rebuilding the list from scratch at this boundary would
silently drop those app-level fields, and the failure mode is invisible.
A leaf materialiser sees `NULL` instead of an error. This contract is
locked by `tests/testthat/test-context-contract.R`, which asserts that a
sentinel value (a marker used only to check that the context survives
the journey), set in the app-level context, reaches a leaf descriptor
unchanged.

### Namespace isolation

Each page gets its own Shiny namespace via
[`shiny::NS()`](https://rdrr.io/pkg/shiny/man/NS.html). This prevents ID
collisions between pages:

``` r
# In materialise.phs_page:
page_ns <- shiny::NS(page_id)
materialise(child, ns = page_ns, context = child_context)
```

## Build flow

The
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
function assembles a complete app in 12 steps.

**Key files:** `R/build_app_core.R`

``` mermaid
flowchart LR
  D["content descriptors"] --> B["build_app_core()"]
  B --> P["per-page materialise()<br/>collect ui + server"]
  P --> A["assemble navbar + pages + footer"]
  A --> S["shiny::shinyApp()"]
```

1.  **Assemble content pages** - combines `home_page` + user `pages`
    into a single list. Home page is always first.

2.  **Read publication-state files** - `meta/phs-app-history.yml` and
    `meta/phs-data-history.yml` (if present). The most recent past entry
    from `phs-data-history.yml` is resolved as
    `context$current_data_release` and drives the home-page meta-strip.
    Missing files are tolerated but structurally invalid files warn at
    build time. See `R/publication_state.R`.

3.  **Pre-check system pages** - determines which about / compliance
    pages will exist by checking config flags. This must happen before
    materialisation so the “About” dropdown can be constructed in one
    pass.

4.  **Collect the declared datasets into the registry** - walks the
    assembled page tree with
    [`collect_data_declarations()`](https://code.publichealthscotland.scot/phsshiny/reference/collect_data_declarations.md)
    and gathers the
    [`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
    object held by each component, keyed by id, into `app_data`. Each
    declaration’s origin (where its rows come from) is then checked with
    [`check_origin_exists()`](https://code.publichealthscotland.scot/phsshiny/reference/check_origin_exists.md),
    so a missing file stops the build here, before any row is read,
    rather than at the first render. No file, function or pin is read at
    this step. A declaration holding a data frame is checked against its
    contract here instead, because its rows are already in memory. The
    step ends by counting what the application is made of with
    [`summarise_app_data()`](https://code.publichealthscotland.scot/phsshiny/reference/summarise_app_data.md),
    which
    [`phs_check_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_check_app.md)
    reports. See “The data registry and where declared data is read”
    below.

5.  **Build base context and materialise content pages** - builds the
    shared `base_context` list (config, metadata, app type, publication
    subtype, home-page id, data-release history, `app_data`) once and
    threads it through every
    [`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
    call. Pages own the per-page header rendering via
    [`phs_home_header_internal()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_home_header_internal.md)
    (home page) or
    [`phs_page_header_internal()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page_header_internal.md)
    (content pages).

6.  **Build combined “More” dropdown** - materialises about and
    compliance pages and the theme-mode selector using a data-driven
    loop. Each page spec defines a config key, generator function, and
    section category:

    ``` r
    about_pages <- list(
      list(key = "compliance.about_app.enabled",
          gen = function() about_app_page(config, metadata),
          section = "about"),
      # ...
    )
    ```

7.  **Build navbar brand** - the only asset here is the logo as the
    title and subtitle live in the per-page header.

8.  **Build banner** - builds the optional banner block (test / beta /
    prerelease / custom / development). The
    [`phs_official_stats_in_dev()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats_in_dev.md)
    wrapper auto-injects a development banner if not manually included.

9.  **Build footer** - assembles the footer from metadata and config.

10. **Assemble UI** - combines navbar, pages, banner, footer, and router
    dependencies into
    [`bslib::page_navbar()`](https://rstudio.github.io/bslib/reference/page_navbar.html).

11. **Compose server functions** - the server first resolves the page
    the session opened on from the URL hash with
    [`resolve_entry_page()`](https://code.publichealthscotland.scot/phsshiny/reference/resolve_entry_page.md)
    and selects that tab if the browser has not already, then runs every
    server function collected from the materialised components:

    ``` r
    composed_server <- function(input, output, session) {
      for (server_fn in all_servers) {
        server_fn(input, output, session)
      }
    }
    ```

12. **Return shinyApp** - the registry and the counts from step 4 are
    attached to the application object as its `phs_app_info` attribute,
    so
    [`phs_check_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_check_app.md)
    can describe an application without starting it.

    ``` r
    shiny::shinyApp(ui = ui, server = composed_server)
    ```

### The data registry and where declared data is read

`R/data_registry.R` holds
[`collect_data_declarations()`](https://code.publichealthscotland.scot/phsshiny/reference/collect_data_declarations.md),
the function step 4 above calls. It walks the page tree once, and for
every `phs_kpi`, `phs_table`, `phs_chart` or `phs_custom` component
whose `data` is a declaration (built with
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md),
checked with
[`is_phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md))
it adds that declaration to the registry, keyed by its id. A component
holding a plain data frame or function, rather than a declaration,
contributes nothing to the registry, because the framework has no name
for that data beyond the component itself. The registry is exposed to
every page as `context$app_data` alongside the rest of `base_context`,
so any part of the framework that needs to know what data the
application shows can read it from the shared context rather than
walking the page tree again itself.

No dataset’s rows are read while the registry is built. Reading happens
later, the first time a component actually needs the data, through
[`process_data_store()`](https://code.publichealthscotland.scot/phsshiny/reference/process_data_store.md)
(`R/phs_data.R`), a single cache kept for the life of the R process. The
store’s key is built from the declaration’s origin:

- a file keys on its path, size and modification time, so an edited file
  is read again
- a function keys on the declaration’s id, so it runs once per process
  regardless of how many sessions or components hold the same
  declaration
- a pin keys on its board, name and resolved version
- a frame is already in memory and needs no key at all

Because the key does not depend on which session or component is asking,
two sessions open on the same worker, or two components on the same
page, share the one read rather than each triggering their own.

### Which page renders first, and what is read before it

A reader can open an application on any page through a bookmarked
address, so the page a session starts on is the one that renders first,
not the home page. Shiny works out which outputs to compute in its first
round trip from what is visible in the browser at the moment it
connects, so the router (`inst/www/js/phs-router.js`,
`activateEntryTab()`) switches to the page named in the address as soon
as the document is ready, which is before Shiny starts. Only that page’s
outputs compute first. The server reads the same address from
`session$clientData$url_hash_initial`, resolves it with
[`resolve_entry_page()`](https://code.publichealthscotland.scot/phsshiny/reference/resolve_entry_page.md)
through the route registry, and selects the tab itself only when the
browser did not.

Nothing page-scoped is read before its page is shown. The registry step
reads no rows, a hidden page’s outputs are suspended by Shiny until the
page is opened, and a declaration’s rows are read through the process
store the first time a component on a visible page asks for them. Once
read they are held for every later session on that worker. A dataset
held only by a page nobody visits is never read at all.

When a change arrives, Shiny marks every output it will affect
`.recalculating` at once, then recomputes them one at a time. The
package fades those outputs within 150 milliseconds rather than Shiny’s
stock half second, and a small script (`phs-busy-state.js`) marks a card
`aria-busy` for as long as any output in it that a reader can see is
faded, so a screen reader hears about every card that is about to
change. A card marked busy also shows a moving bar, which keys on the
same attribute, so what is seen and what is heard cannot disagree. On a
KPI card the bar runs along the card’s top edge. On a table or chart it
runs along the top of the content, below the card’s header, so it stays
plainly attached to one card when cards are stacked. Recomputing keeps
the old content in place rather than showing the loading placeholder
again, because a placeholder would clear the figures a reader is
comparing against and move the page on every change.

If the connection to the server drops, which on Posit Connect most often
happens when a page is left open past its idle timeout, Shiny’s grey
overlay is hidden and a banner takes its place. It says the page has
stopped updating and what still works, and offers a reload that returns
the reader to the page they were on. Control panels, forms, buttons and
downloads are frozen at the same moment, so the figures on screen are
never shown under filter settings they no longer match, while reading,
sorting and paging tables, and moving between pages already drawn carry
on. Frozen controls are disabled rather than hidden, so a screen reader
still reads them, with their values, as unavailable, and the pointer
shows they cannot be used. The banner stays pinned under the navigation
and any application banner at every width, and its message is kept to
two sentences because it can stack beneath one. A placeholder that can
no longer load says so, and no card is left marked busy. If Shiny
reconnects, everything is undone. The banner’s words sit in the page,
from
[`phs_disconnect_ui()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disconnect_ui.md)
in `R/phs_disconnect.R`, and the behaviour in `phs-disconnect.js`.

A dataset that carries a contract is checked against it on the same
read. A data frame given directly is checked when the application is
built instead, because its rows are already in memory. The check costs
nothing on a dataset with no contract, which is most of them to begin
with.

Until a component’s data has been read, it shows a placeholder at the
shape the data will take. The column names come from the contract where
there is one, from the data where it is already in memory, and from
nowhere otherwise, which is the same order the rest of the package takes
a dataset’s shape in. A table’s placeholder is a real table carrying the
loaded table’s own class, so its header, rows and paging strip sit where
the loaded ones will, with numeric columns right-aligned as the table
aligns them. A chart’s data tab holds the same placeholder for its own
table. A KPI’s placeholder sits on the line the figure will occupy, and
a chart’s is a small glyph moving between bars and a line, since the
drawing function could produce either. Every placeholder is hidden from
assistive technology, which hears the card’s own busy state instead, and
stops moving for a reader who has asked their system for less motion.

## Creating a new component

Adding a new content descriptor follows a six-step pattern:

1.  Define the constructor
2.  Add a print method
3.  Add the
    [`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
    method
4.  Add styling with SCSS
5.  Write tests
6.  Write documentation

A full worked example, with the accessibility and theming rationale at
each step, is in
[`vignette("tutorial-create-a-component")`](https://code.publichealthscotland.scot/phsshiny/articles/tutorial-create-a-component.md).

## Configuration system

The configuration system is used to identify where the config of app
structure, metadata, or other requirements come from. The app-producer
specification is the final step to ensure it gets top priority.

**Key files:** `R/phs_config.R`

The configuration hierarchy:

    1. Package defaults (inst/config/default-config.yml)
             ↓ overridden by
    2. Environment config (via config package: dev/test/production)
             ↓ overridden by
    3. App-level config (passed to phs_app() / phs_publication())

### Accessing config

``` r
# Dot-notation traversal
phs_config_get("compliance.accessibility_statement.enabled")
phs_config_get("app.banner.type")

# With config object (used internally)
phs_config_get("compliance.about_app.enabled", config = config)

# Runtime mutation (for reactive apps)
phs_config_set("app.title", "New Title")
```

### Adding a config option

1.  Add the key and its default to `inst/config/default-config.yml`,
    with a comment on the same line (or directly above) saying what it
    does and what reads it. The configuration reference and its test are
    generated from that comment, so an undescribed key fails the test.
2.  Read it where it is needed with `phs_config_get("section.key")`.
    Reading a key without a `default` is an error when the key is
    absent, so a key the package itself reads always comes from the yaml
    file.

## ID generation

phsshiny generates two types of IDs, content and navigation.

**Key files:** `R/utils_id.R`

### Content IDs

Used for Shiny output elements (tables, charts). Generated from
descriptors using a positional pattern:

    content-{page_index}-{section_index}-{item_index}

Example: `content-1-2-3` means page 1, section 2, item 3.

If a descriptor has a custom `id`, it is used directly (after
sanitisation).

### Navigation IDs

Used for navbar tabs and URL routing. Generated from page titles:

``` r
"Summary"            → "summary"
"Vaccination uptake" → "vaccination-uptake"
```

A topic’s child pages get a hierarchical id and a matching route. The
two join differently, because the id is used for Shiny namespacing and
CSS selectors, where a `/` is illegal:

``` r
# Topic "Vaccination uptake" → child "MMR"
"vaccination-uptake__mmr"   # page_id, joined with '__'
"vaccination-uptake/mmr"    # route, joined with '/'
```

## Server composition

Server functions from materialised components are composed into one:

``` r
# Collected during materialisation
all_servers <- list(
  table_server_fn_1,
  chart_server_fn_2,
  custom_server_fn_3
)

# Composed in build_app_core()
composed_server <- function(input, output, session) {
  for (fn in all_servers) {
    fn(input, output, session)
  }
}
```

All servers share the same `input`, `output`, and `session`. Namespace
isolation via [`shiny::NS()`](https://rdrr.io/pkg/shiny/man/NS.html)
prevents ID collisions.

### Adding server logic to a component

If your component needs reactive behaviour:

``` r
materialise.phs_widget <- function(x, ns = shiny::NS(NULL),
                                   context = list(), ...) {
  output_id <- ns(x$id)

  ui <- htmltools::tags$div(
    shiny::textOutput(output_id)
  )

  server <- function(input, output, session) {
    output[[x$id]] <- shiny::renderText({
      paste(x$title, ":", x$value)
    })
  }

  list(ui = ui, server = server)
}
```

The server function is collected and called during app initialisation.

## Routing system

The routing system is the approach used to map the application content
to a specific URL, allowing a user to navigate to a specific page,
bookmark, and share content more directly. See more in
[`vignette("navigation-and-routing")`](https://code.publichealthscotland.scot/phsshiny/articles/navigation-and-routing.md).

**Key files:** - `inst/www/js/phs-router.js` — client-side routing -
`R/route_constants.R` — shared constants - `R/build_app_core.R` —
server-side handler

Hash-based URL routing:

    /#/                  → Home (default tab)
    /#/about-data        → About-the-data page
    /#/topic/group-a     → Topic child page

### How it works

1.  **Tab → URL**: when a user clicks a tab, `shiny:inputchanged` fires.
    The router updates `window.location.hash`.
2.  **Page load**: at document-ready, before Shiny starts,
    `activateEntryTab()` activates the page named in the hash so only
    that page’s outputs compute in Shiny’s first round trip. The server
    reads the same hash from `session$clientData$url_hash_initial`,
    resolves it with
    [`resolve_entry_page()`](https://code.publichealthscotland.scot/phsshiny/reference/resolve_entry_page.md),
    and calls
    [`bslib::nav_select()`](https://rstudio.github.io/bslib/reference/nav_select.html)
    only if the tab the browser reports differs.
3.  **Back, forward, internal links and
    [`phs_navigate()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate.md)**:
    the router sends the target page id as the `phs-nav-goto` input, and
    an `observeEvent` in `build_app_core.R` receives it and calls
    [`bslib::nav_select()`](https://rstudio.github.io/bslib/reference/nav_select.html).

### Programmatic navigation

From R code (e.g., in
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
server):

``` r
# Use phs_internal_link() in UI
phs_internal_link("About this data", "about-data")

# Or navigate programmatically in server
bslib::nav_select("phs-nav", "about-data", session = session)
```

## Theme system

The theme system is designed to use tokens that can be attached to
multiple components. This allows for the design system to be centralised
so updates or changes can be made in one place, it is also the
foundation of the theme system.

**Key files:** - `R/phs_theme.R` — theme construction and caching -
`R/utils_theme.R` — token parsing, cache invalidation

### SCSS architecture

    inst/sass/
    ├── phs-brand.scss          ← Design tokens (source of truth)
    ├── phs-theme-modes.scss    ← CSS custom properties (light/dark)
    ├── phs-base.scss           ← Bootstrap variable mappings
    ├── phs-components.scss     ← Component entry point (imports)
    ├── phsshiny.scss           ← Main bundle (imports all above)
    └── components/             ← Component partials
        ├── _navbar.scss
        ├── _header.scss
        ├── _banner.scss
        ├── _main-content.scss
        ├── _footer.scss
        ├── _control-bar.scss
        ├── _toc.scss
        ├── _section-layout.scss
        ├── _sections.scss
        ├── _kpi.scss
        ├── _text-block.scss
        ├── _tables.scss
        ├── _cards.scss
        ├── _dashboard.scss
        ├── _forms.scss
        ├── _inputs.scss
        ├── _modal.scss
        ├── _compliance.scss
        └── _links.scss

### Token flow

    phs-brand.scss ($phs-purple, $phs-spacing-scale, ...)
         ↓
    phs-theme-modes.scss (--phs-color-primary, --phs-color-bg, ...)
         ↓
    components/*.scss (use CSS custom properties for all colours)
         ↓
    phs_theme() (maps tokens to bs_theme() for Bootstrap integration)

### Adding styles for a new component

1.  Create `inst/sass/components/_mycomponent.scss`
2.  Use CSS custom properties (`var(--phs-color-*)`) for all colours
3.  Use `map-get($phs-spacing-scale, N)` for spacing
4.  Add `@import 'components/mycomponent';` to `phs-components.scss`
5.  Test in both light and dark modes

### Theme caching

[`phs_theme()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_theme.md)
caches built theme objects keyed by `(preset, brand)`. Use
[`phs_invalidate_theme_cache()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_invalidate_theme_cache.md)
during development:

``` r
# After modifying SCSS tokens
phsshiny:::phs_invalidate_theme_cache()
theme <- phs_theme()  # Rebuilds from scratch
```

## Developer internals

This section documents the private surfaces a contributor will need to
understand before extending the package. Public-API documentation lives
across the vignettes, everything below is the “private side” the
framework relies on.

### Publication-subtype dispatch chain

**Key files:** `R/phs_publication.R`, `R/phs_app.R`,
`R/build_publication.R`, `R/build_data_explorer.R`.

The three subtype wrappers
([`phs_accredited_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accredited_official_stats.md),
[`phs_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats.md),
[`phs_official_stats_in_dev()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_official_stats_in_dev.md))
are thin aliases that fix the `type` argument and apply subtype-specific
defaults before delegating to
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md):

    phs_accredited_official_stats(title, ...)
        │ delegates to an internal subtype helper
        ▼
    phs_publication_subtype_app(subtype, label, ...)
        │ errors if metadata$publication_type was supplied by the caller
        │ sets metadata$publication_type = label (e.g. "Official statistics")
        │ sets metadata$publication_subtype = subtype
        │ in-dev variant auto-injects a development banner when none is given
        ▼
    phs_publication(title, ..., metadata)
        ▼
    phs_app(type = "publication", ..., metadata)
        │ merges config (package defaults + env + caller overrides)
        ▼
    build_app_core(title, home_page, pages, metadata, config, banner, ...)

Each wrapper has a constrained signature — for example,
[`phs_accredited_official_stats()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accredited_official_stats.md)
does not expose `metadata$publication_type`, because the type is fixed
by the wrapper itself. Generic
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
keeps the free-text field for reporting types that don’t map to a
subtype.

### Per-page header rendering

**Key files:** `R/components_header.R`.

Each page owns its header. `materialise.phs_page` emits:

``` html
<main>
  <header class="phs-page-header"> ... </header>
  <section> ... </section>
  ...
</main>
```

The header is rendered by one of three internal builders, chosen by the
page’s role:

| Page role                 | Builder                                                                                                                                 | Chrome                                                        |
|---------------------------|-----------------------------------------------------------------------------------------------------------------------------------------|---------------------------------------------------------------|
| Home page (publication)   | [`phs_home_header_internal()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_home_header_internal.md)                   | Pub-bar, eyebrow, display H1, lede, meta-strip, subtype badge |
| Content page (any)        | [`phs_page_header_internal()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page_header_internal.md)                   | Eyebrow, H1, optional subtitle, subtype badge                 |
| Dashboard (data explorer) | [`phs_page_header_internal()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_page_header_internal.md) (compact variant) | Eyebrow, H1, optional subtitle                                |

The meta-strip resolves its values from `context$current_data_release`
(populated from `phs-data-history.yml` in step 2 of the build flow) and
falls back to `metadata$*` keys when the state file is absent.

### Page-level TOC mechanism

`phs_page(toc = TRUE)` opts a page into a left-column anchor list. Three
pieces collaborate:

1.  **Descriptor side** — `build_toc_from_page(page, page_id)` in
    `R/toc_sidebar.R` walks the page’s titled top-level sections,
    generates stable slug-based anchor IDs (de-duplicated via
    [`ensure_unique_ids()`](https://code.publichealthscotland.scot/phsshiny/reference/ensure_unique_ids.md)),
    and builds the `<aside>` with the ARIA disclosure pattern.
2.  **Materialiser side** — `materialise.phs_page` lifts the per-page
    header out of `<main>` for any page with a contents list or a filter
    sidebar, via
    [`assemble_page_grid()`](https://code.publichealthscotland.scot/phsshiny/reference/assemble_page_grid.md),
    so the header spans every grid column, then injects the anchor IDs
    onto each section’s `<section>` element via
    [`htmltools::tagAppendAttributes()`](https://rstudio.github.io/htmltools/reference/tagAppendAttributes.html).
3.  **Client side** — `inst/www/js/phs-toc.js` attaches an
    `IntersectionObserver` per TOC, maintains `aria-current="location"`
    on the active link as the user scrolls, and routes click events
    through `window.__phsRouter.scrollToSection()` so the URL stays in
    lock-step with the visible section.

### Publication-state schema registry

`R/publication_state.R` implements a tiny schema registry for the two
state files. Each schema declares:

- the `kind` (`"app_history"`, `"data_history"`)
- the on-disk path (relative to the project root)
- the validator (required fields, types, schema-version handling)
- the resolver (which entry is “current today”)

CRUD helpers
([`phs_create_app_release()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_create_app_release.md),
[`phs_read_app_history()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_read_app_history.md),
[`phs_create_data_release()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_create_data_release.md),
[`phs_read_data_history()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_read_data_history.md))
all dispatch through the registry so adding a third state file is a
small, structured change.

Files are read once per
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
call (step 2) and the resolved values are threaded through the build
context. Tests can short-circuit the file reads by passing explicit
history values into the context.

### Internal validator API

All public-facing constructors validate inputs via
`R/utils_validators.R`. The validators share an interface so the errors
are uniform regardless of which descriptor raised them.

| Validator                           | Accepts                   | Common option                     |
|-------------------------------------|---------------------------|-----------------------------------|
| `validate_string(x, name)`          | length-1 character        | `allow_null = TRUE`               |
| `validate_numeric(x, name)`         | length-1 numeric          | `allow_null = TRUE`, `min`, `max` |
| `validate_logical(x, name)`         | length-1 logical          | `allow_null = TRUE`               |
| `validate_choice(x, name, choices)` | length-1 character in set | `allow_null = TRUE`               |
| `validate_html_id(x, name)`         | valid HTML id slug        | —                                 |
| `validate_function(x, name)`        | function                  | `allow_null = TRUE`               |
| `assert_that(condition, message)`   | TRUE                      | —                                 |

When adding a new descriptor, validate every public argument with one of
these helpers. Tests then have a stable set of error messages to assert
against — see `tests/testthat/test-utils_validators.R`.

### Shared filter / control-panel plumbing

Page-level and dashboard-level control-panel resolution is centralised
in `resolve_page_controls()` (defined at the top of
`R/materialise_layout.R`). Both `materialise.phs_page` and
`materialise.phs_dashboard` delegate to it, so the smart-default,
explicit-`FALSE` warning, and global-filter injection rules stay in
lock-step.

Data components (`phs_kpi`, `phs_table`, `phs_chart`) share a single
server scaffold via
[`build_data_component_server()`](https://code.publichealthscotland.scot/phsshiny/reference/build_data_component_server.md)
in `R/utils_filters.R`. It wires the filtered-data-and-outcomes bundle
([`make_filtered_bundle()`](https://code.publichealthscotland.scot/phsshiny/reference/make_filtered_bundle.md)),
the per-component filter caption
([`build_component_filter_caption()`](https://code.publichealthscotland.scot/phsshiny/reference/build_component_filter_caption.md)),
and the panel module’s `session$userData` lookup, so the per-type server
bodies only need to worry about type-specific rendering.

Batch-mode reactive plumbing (staged values, apply observer, unsaved
indicator) lives in `R/utils_filter_batch.R` and is invoked from
`materialise.phs_control_panel` only when `mode = "batch"`. Instant mode
bypasses the batch manager entirely.

## File organisation

### R/ directory conventions

| Pattern             | Purpose                               | Examples                                                                                                                                             |
|---------------------|---------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------|
| `phs_*.R`           | Core framework functions              | `phs_app.R`, `phs_content.R`, `phs_theme.R`                                                                                                          |
| `build_*.R`         | App assembly logic                    | `build_app_core.R`, `build_publication.R`                                                                                                            |
| `components_*.R`    | UI components                         | `components_navbar.R`, `components_footer.R`                                                                                                         |
| `*_pages.R`         | Auto-generated pages                  | `compliance_pages.R`, `about_pages.R`                                                                                                                |
| `utils_*.R`         | Utilities                             | `utils_validators.R`, `utils_filters.R`, `utils_filter_batch.R`                                                                                      |
| `materialise*.R`    | Descriptor → UI/server, split by role | `materialise.R` (dispatcher), `materialise_layout.R` (arrangers), `materialise_components.R` (content), `materialise_form.R`, `materialise_inputs.R` |
| `route_constants.R` | Navigation constants                  | Page IDs, nav element IDs                                                                                                                            |

### inst/ directory

| Directory          | Purpose                                 |
|--------------------|-----------------------------------------|
| `config/`          | Default YAML configuration              |
| `sass/`            | SCSS styling source files               |
| `sass/components/` | Component SCSS                          |
| `www/js/`          | Client-side JavaScript                  |
| `www/img/`         | Images and logos                        |
| `templates/`       | Markdown templates for compliance pages |

## Development workflow

``` r
# 1. Make changes to R/ or inst/ files

# 2. Generate documentation
devtools::document()

# 3. Run tests
devtools::test()

# 4. Check package
devtools::check()

# 5. Test with example apps

# 6. Build documentation site
pkgdown::build_site()
```

### After SCSS changes

``` r
# Invalidate cached theme objects
phsshiny:::phs_invalidate_theme_cache()

# Update YAML fallback from SCSS tokens
phsshiny:::generate_brand_yaml()

# Test both light and dark modes
```

## Extension points

### Using `phs_custom()`

App producers who need UI or server logic the package doesn’t yet cover,
use
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md).
It takes a UI object (or a function of `ns`) and an optional
`function(input, output, session)` server body, and the framework
materialises it alongside everything else.

``` r
phs_custom(
  ui = function(ns) shiny::plotOutput(ns("my_plot")),
  server = function(input, output, session) {
    output$my_plot <- shiny::renderPlot(plot(1:10))
  }
)
```

The
[`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
function is **not exported**. It is the internal bridge between a
descriptor layer and the Shiny out, adding methods outside the package
is not supported. Keeping it internal allows the rendering layer to
change without breaking apps. Everything below this section is an
extension point for contributors working on the phsshiny package, not
for app producers.

If you are regularly using or repeating the same thing
in[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md),
that could be a signal the package is missing something. Raise it as an
issue rather than working around the boundary.

### Build pass-throughs

`build_publication.R` and `build_data_explorer.R` are thin wrappers
around
[`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md).
They exist as extension points for template-specific logic (for example
publication-only metadata processing or explorer-specific control
defaults). Currently they pass through directly.

### Custom compliance pages

The auto-generated compliance pages (accessibility, privacy, cookies,
terms, contact) use markdown templates in `inst/templates/`. These can
be customised via config or replaced entirely.

### Theme presets

Currently two presets: `"phs"` (standard with auto dark mode) and
`"phs-dark"` (forced dark mode). Additional presets could be added by
extending the
[`phs_theme()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_theme.md)
function.
