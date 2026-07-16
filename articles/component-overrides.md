# Component overrides over bslib and DT

## Why this document exists

phsshiny ships PHS-branded styling on top of two libraries we don’t
control: **bslib** (which itself wraps Bootstrap 5) and **DT** (the
DataTables HTML widget). Both libraries make styling choices we
override, including borders, padding, header colours, focus, and
pagination. The override surface is large enough that a mapped overview
is useful.

This vignette catalogues the overrides, including the classes, where the
SCSS lives, and which compromises (`!important`, scoped wrappers).

## bslib overrides

### Card structure

[`bslib::card()`](https://rstudio.github.io/bslib/reference/card.html)
produces:

``` html
<div class="card">
  <div class="card-header">...</div>
  <div class="card-body">...</div>
  <div class="card-footer">...</div>
</div>
```

PHS overrides this in two layers:

1.  **`R/phs_card.R`** wraps
    [`bslib::card()`](https://rstudio.github.io/bslib/reference/card.html)
    and appends a `phs-card` class to the outer element. Use
    `phs_card_internal(variant = "chart")` or
    `phs_card_internal(variant = "table")` at every call site so
    selectors can scope to `.phs-card .card-*` instead of bare
    `.card .card-*`. The scoped form beats bslib’s default at equal
    specificity because we ship after bslib in `phsshiny.scss`.
2.  **`inst/sass/components/_data-card.scss`** owns the chart + table
    card chrome (header padding, action row, metadata footer, download
    button). **`inst/sass/components/_tables.scss`** is now DT-only.

The CSS-cascade pattern phsshiny uses:

``` scss
// Bad — fights bslib at equal specificity, forces !important
.card .card-header { padding: 0 !important; }

// Better — phs-card scope beats the bslib default, no !important needed
.phs-card .card-header { padding: 0; }
```

### Navbar

[`bslib::page_navbar`](https://rstudio.github.io/bslib/reference/page_navbar.html)
generates a tablist with `role="tablist"` / `role="tab"` /
`role="tabpanel"` attributes. For a primary navigation bar these are
semantically incorrect and they break keyboard navigation (tab key won’t
move between tabs, only arrow keys). `phs-navbar.js` strips the roles,
sets `tabindex="0"` on top-level nav links, and maintains
`aria-current="page"` on the active link.

A `MutationObserver` watches for bslib re-applying the attributes after
its initial tab binding runs and re-strips them. The override is
documented at the head of `phs-navbar.js`.

### Tab panes

bslib’s tabs use Bootstrap’s `tab.js` for animated pane switching plus
its own `shiny:bound-tab-input` for server-side input tracking. We leave
both alone — Bootstrap’s `data-bs-toggle="tab"` still drives the visual
switch and Shiny’s `input$["phs-nav"]` still updates. Only the ARIA
roles are stripped, because Bootstrap’s `tab.js` only manages tabindex
on `[role="tab"]` elements.

### Colour contrast warnings

bslib runs WCAG contrast checks during
[`shiny::devmode()`](https://rdrr.io/pkg/shiny/man/devmode.html) and
warns about utility classes whose default foreground/background combo
doesn’t pass AA. PHS apps don’t use most of those classes, and the
warnings were drowning out messages we care about. The fix is in two
parts:

1.  `inst/sass/phs-base.scss` aliases every named Bootstrap colour
    (`$blue`, `$indigo`, `$pink`, `$cyan`, …) onto a PHS token so any
    `text-bg-<colour>` utility an app uses passes contrast
    automatically.
2.  `R/phsshiny.R` `.onLoad()` sets
    `options(bslib.color_contrast_warnings = FALSE)` unless the consumer
    has already set it explicitly.

See
[`vignette("dev-mode")`](https://public-health-scotland.github.io/phsshiny/articles/dev-mode.md)
for how to re-enable the warnings while developing custom utility-class
combinations.

## DT overrides

[`DT::datatable`](https://rdrr.io/pkg/DT/man/datatable.html) injects
styles three ways:

1.  **Static stylesheet** (`jquery.dataTables.css`) loaded at widget
    initialisation.
2.  **Runtime inline styles** on `.dataTables_wrapper` for column-width
    measurement and pagination layout.
3.  **Per-cell inline styles** from `escape = FALSE` content authored by
    the app producer.

phsshiny overrides (1) and (2) with `inst/sass/components/_tables.scss`:

| DT class                                        | PHS override                                                  | Reason                                                       |
|-------------------------------------------------|---------------------------------------------------------------|--------------------------------------------------------------|
| `.dataTables_wrapper`                           | `padding: 0 !important; margin: 0 !important;`                | Fights DT’s default 1em padding that disrupts the card body. |
| `table.dataTable thead th`                      | Transparent bg, no borders, sentence-case heading             | PHS brand spec: 2px purple rule under header, no zebra.      |
| `table.dataTable tbody td`                      | `border-bottom: 1px solid var(--phs-color-section-separator)` | Row separator without vertical rules.                        |
| `.dataTables_paginate .paginate_button.current` | `background-color: var(--phs-color-primary)`                  | Active pagination cell uses phs-purple.                      |
| `.dataTables_filter input[type=search]`         | PHS border-radius, 300px width                                | Replaces DT’s default narrow input.                          |

DT cannot measure column widths inside a `display: none` tab pane, so
`phs-tab-download.js` adds a `shown.bs.tab` listener that calls
`DataTable.columns.adjust().draw(false)` once the pane becomes visible.

## The `!important` budget

phsshiny ships many `!important` declarations across SCSS, split
roughly:

| File                | Proportion | Reason                                         |
|---------------------|------------|------------------------------------------------|
| `_tables.scss`      | 30%        | DT runtime-inline-style overrides              |
| `_cards.scss`       | 20%        | bslib card chrome (overflow, padding)          |
| `_navbar.scss`      | 15%        | Bootstrap navbar layout                        |
| `_control-bar.scss` | 15%        | Reset / apply confirm-panel visibility toggles |
| `phs-base.scss`     | 5%         | Skip-link visibility, `.phs-hidden` utility    |
| `_toc.scss`         | \<5%       | bslib forcing `[hidden]` reset                 |
| `_inputs.scss`      | \<5%       | Selectize override                             |
| `_data-card.scss`   | \<5%       | Action row inside card-body                    |

The plan is to reduce this, depending on bslib’s changes and migration
to other tools. A test in `tests/testthat/test-modular-audit.R` tracks
the total so the count can’t grow silently.

### Adding a new override

When you find yourself reaching for `!important` on a bslib or DT
selector, walk through this checklist first:

1.  **Can a scoped wrapper class beat the bslib default?** If you’re
    already inside a `.phs-card` or similar wrapper, write the rule
    without `!important`. The scoped wrapper class has higher
    specificity than bslib’s bare `.card .card-header`, and we ship
    after bslib so a tie resolves to our implementation.
2.  **Is the offending style runtime-injected by DT JavaScript?** If
    yes, `!important` is the only reliable defence — DT writes
    `element.style.* = ...` which beats every selector regardless of
    specificity. Add the `!important` with a same-line comment
    explaining what DT injects.
3.  **Is the SCSS already in the right file?** Chart and table shared
    chrome belongs in `_data-card.scss`, DT-only styling belongs in
    `_tables.scss`, and navbar lives in `_navbar.scss`. Moving an
    override to the correct file often makes the specificity question
    simpler.

The audit test in `test-modular-audit.R` won’t fail when you add a
necessary `!important` — but it does maintain a limit that, if exceeded,
prompts for a reason why.
