# Design tokens reference

## Overview

Design tokens are the foundational values that define PHS visual
identity: colours, spacing, typography, and layout constraints. They are
the single source of truth for all styling across phsshiny applications.

**Source file:** `inst/sass/phs-brand.scss`

Tokens flow through three layers:

1.  **SCSS variables** (`$phs-purple`, `$phs-spacing-scale`) —
    compile-time constants
2.  **CSS custom properties** (`--phs-color-primary`, `--phs-color-bg`)
    — runtime values that change between light and dark mode
3.  **R theme builder**
    ([`phs_theme()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_theme.md))
    — maps tokens to Bootstrap 5 variables via bslib

## Colour palette

PHS has four primary brand colours, each with tints at 80%, 50%, 30%,
and 10% intensity, plus four supporting brand colours and three greys.

### Main colour palette

| Name      | SCSS Variable    | Hex       | Use                                                      |
|-----------|------------------|-----------|----------------------------------------------------------|
| Purple    | `$phs-purple`    | `#3f3685` | Primary brand colour, navbar active, links               |
| Magenta   | `$phs-magenta`   | `#9b4394` | Secondary brand colour, focus rings, warnings            |
| Blue      | `$phs-blue`      | `#0078d4` | Supporting brand colour, hyperlinks, info states         |
| Green     | `$phs-green`     | `#83bb26` | Supporting brand colour, success states, positive trends |
| Rust      | `$phs-rust`      | `#c73918` | Supplementary, danger or error states, negative trends   |
| Graphite  | `$phs-graphite`  | `#948da3` | Supplementary                                            |
| Teal      | `$phs-teal`      | `#1e7f84` | Supplementary                                            |
| Liberty   | `$phs-liberty`   | `#6b5c85` | Supplementary                                            |
| Dark grey | `$phs-dark-grey` | `#333333` | Body text, foreground                                    |

### Tints

Each primary colour has four tints for lighter backgrounds and states.

| Tint | Purple (example)             | Pattern            |
|------|------------------------------|--------------------|
| 80%  | `$phs-purple-80` → `#655e9d` | `$phs-{colour}-80` |
| 50%  | `$phs-purple-50` → `#9f9bc2` | `$phs-{colour}-50` |
| 30%  | `$phs-purple-30` → `#c9c7f2` | `$phs-{colour}-30` |
| 10%  | `$phs-purple-10` → `#ecebf3` | `$phs-{colour}-10` |

The 10% tints are used for alert/badge backgrounds. The 80% tints are
used for dark mode brand colours (lighter for contrast on dark
backgrounds).

### Greys

| Name   | Variable       | Hex       | Use                 |
|--------|----------------|-----------|---------------------|
| Light  | `$grey-light`  | `#f5f5f5` | Surface backgrounds |
| Medium | `$grey-medium` | `#cccccc` | Borders, separators |
| Dark   | `$grey-dark`   | `#666666` | Muted text, labels  |

### Semantic mappings

Semantic tokens map brand colours to functional roles. These are the
tokens used in component styling — never use raw brand colours directly.

| Semantic      | Maps to          | Purpose                     |
|---------------|------------------|-----------------------------|
| `$primary`    | `$phs-purple`    | Primary actions             |
| `$secondary`  | `$phs-magenta`   | Secondary actions           |
| `$tertiary`   | `$phs-blue`      | Tertiary / information      |
| `$success`    | `$phs-green`     | Positive outcomes           |
| `$info`       | `$phs-teal`      | Informational               |
| `$warning`    | `$phs-magenta`   | Warnings                    |
| `$danger`     | `$phs-rust`      | Errors, destructive actions |
| `$background` | `#ffffff`        | Page background             |
| `$foreground` | `$phs-dark-grey` | Body text                   |

### Component semantic tokens

| Token               | Maps to          | Purpose                                                                                                                                                        |
|---------------------|------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `$surface-color`    | `$grey-light`    | Card backgrounds, panels                                                                                                                                       |
| `$border-color`     | `$grey-medium`   | Default borders                                                                                                                                                |
| `$separator-color`  | `$grey-medium`   | Section dividers                                                                                                                                               |
| `$label-color`      | `$grey-dark`     | KPI labels, metadata                                                                                                                                           |
| `$heading-color`    | `$phs-dark-grey` | Section / page headings                                                                                                                                        |
| `$link-color`       | `#0061ab`        | Hyperlinks — a darker relative of `$phs-blue`, needed because `$phs-blue` itself falls short of the contrast a normal-size link needs against `$surface-color` |
| `$focus-ring-color` | `$phs-magenta`   | Focus indicator for accessibility                                                                                                                              |

## CSS custom properties

At runtime, design tokens are available as CSS custom properties. These
change between light and dark mode — always use CSS custom properties
(not SCSS variables) in component styling.

### Core properties

| Property                | Light     | Dark      | Purpose               |
|-------------------------|-----------|-----------|-----------------------|
| `--phs-color-bg`        | `#ffffff` | `#1a1a2e` | Page background       |
| `--phs-color-fg`        | `#333333` | `#e8e8e8` | Body text             |
| `--phs-color-primary`   | `#3f3685` | `#9f9bc2` | Primary brand         |
| `--phs-color-secondary` | `#9b4394` | `#cda1c9` | Secondary brand       |
| `--phs-color-tertiary`  | `#0078d4` | `#80bcea` | Tertiary brand colour |

### Surface properties

| Property                      | Light     | Dark                 | Purpose                             |
|-------------------------------|-----------|----------------------|-------------------------------------|
| `--phs-color-surface`         | `#ffffff` | `#252542`            | Card backgrounds                    |
| `--phs-color-surface-variant` | `#f5f5f5` | `#2d2d4a`            | Layered elements, visual separation |
| `--phs-color-surface-hover`   | `#ecebf3` | `rgba(purple, 0.15)` | Hover states                        |

### Border and text properties

| Property                        | Light     | Dark      |
|---------------------------------|-----------|-----------|
| `--phs-color-border`            | `#cccccc` | `#3d3d5c` |
| `--phs-color-border-strong`     | `#333333` | `#5d5d7c` |
| `--phs-color-text-muted`        | `#666666` | `#b5aec2` |
| `--phs-color-text-heading`      | `#333333` | `#e8e8e8` |
| `--phs-color-section-separator` | `#cccccc` | `#3d3d5c` |

### Interactive properties

| Property                 | Light     | Dark      |
|--------------------------|-----------|-----------|
| `--phs-color-link`       | `#0061ab` | `#80bcea` |
| `--phs-color-link-hover` | `#00365f` | `#b3d7f2` |
| `--phs-color-focus`      | `#1e7f84` | `#8fbfc2` |
| `--phs-color-focus-ring` | `#9b4394` | `#cda1c9` |

### Status colours (solid backgrounds)

For badges, buttons, and elements with full-strength backgrounds:

| Property                        | Light     | Dark      |
|---------------------------------|-----------|-----------|
| `--phs-color-status-primary`    | `#3f3685` | `#9f9bc2` |
| `--phs-color-status-primary-fg` | `#ffffff` | `#1a1a2e` |
| `--phs-color-status-success`    | `#83bb26` | `#9cc951` |
| `--phs-color-status-danger`     | `#c73918` | `#d26146` |

### Alert colours (light backgrounds)

For alerts, banners, and elements with tinted backgrounds:

| Property                       | Light     | Dark                   |
|--------------------------------|-----------|------------------------|
| `--phs-color-alert-primary-bg` | `#ecebf3` | `rgba(purple-80, 0.2)` |
| `--phs-color-alert-primary-fg` | `#3f3685` | `#c9c7f2`              |
| `--phs-color-alert-success-bg` | `#f3f8e9` | `rgba(green-80, 0.2)`  |
| `--phs-color-alert-danger-bg`  | `#f9ebe8` | `rgba(rust-80, 0.2)`   |

### Trend indicator colours

Used by KPI trend badges:

| Property                        | Light               | Dark                  |
|---------------------------------|---------------------|-----------------------|
| `--phs-color-trend-positive-bg` | `rgba(green, 0.15)` | `rgba(green-80, 0.2)` |
| `--phs-color-trend-positive-fg` | green darkened      | `#c1dd93`             |
| `--phs-color-trend-negative-bg` | `rgba(rust, 0.15)`  | `rgba(rust-80, 0.2)`  |
| `--phs-color-trend-negative-fg` | `#c73918`           | `#e39c8c`             |

### Shadow properties

Flat design — no card shadows by default:

| Property                | Light                        | Dark                        |
|-------------------------|------------------------------|-----------------------------|
| `--phs-shadow-card`     | `none`                       | `none`                      |
| `--phs-shadow-dropdown` | `0 2px 8px rgba(0,0,0,0.08)` | `0 2px 8px rgba(0,0,0,0.3)` |

### Border radius

A near-flat radius scale, close to square, in keeping with the wider
organisational brand. Does not vary between light and dark mode.

| Property                  | Value   | Common use                                        |
|---------------------------|---------|---------------------------------------------------|
| `--border-radius`         | `2px`   | Default — buttons, inputs, dropdown menus         |
| `--border-radius-lg`      | `4px`   | Prominent surfaces — modals, chart/table cards    |
| `--border-radius-sm`      | `2px`   | Subtle — badges, compact inputs                   |
| `--bs-border-radius-pill` | `50rem` | Full pill — KPI trend chips, header status badges |

### KPI-specific properties

| Property                    | Default                              |
|-----------------------------|--------------------------------------|
| `--phs-kpi-label-color`     | `#666666` (light) / `#8888a0` (dark) |
| `--phs-kpi-label-size`      | `0.6875rem`                          |
| `--phs-kpi-label-weight`    | `600`                                |
| `--phs-kpi-label-spacing`   | `0.05em`                             |
| `--phs-kpi-label-transform` | `uppercase`                          |
| `--phs-kpi-value-size`      | `1.75rem`                            |
| `--phs-kpi-value-weight`    | `700`                                |

## Spacing scale

A 4px-based spacing scale is used for consistent layout rhythm.

| Scale key | Value  | Common use                         |
|-----------|--------|------------------------------------|
| `1`       | `4px`  | Tight gaps, icon margins           |
| `2`       | `8px`  | Small padding, compact spacing     |
| `3`       | `12px` | Table cell padding, medium gaps    |
| `4`       | `16px` | Standard padding (cards, sections) |
| `6`       | `24px` | Section padding, card header sides |
| `8`       | `32px` | Section margins, large spacing     |
| `10`      | `40px` | Extra-large gaps                   |
| `12`      | `48px` | Major section breaks               |
| `16`      | `64px` | Page-level spacing                 |

### Using in SCSS

``` scss
// Access spacing values in component SCSS
padding: map-get($phs-spacing-scale, 4);        // 16px
margin-bottom: map-get($phs-spacing-scale, 8);  // 32px
gap: map-get($phs-spacing-scale, 2);            // 8px
```

## Typography

| Token                    | Value               | Purpose               |
|--------------------------|---------------------|-----------------------|
| `$phs-font-family-base`  | `"Source Sans 3"`   | Body text             |
| `$font-family-heading`   | `"Source Sans 3"`   | Headings              |
| `$font-family-monospace` | `"Source Code Pro"` | Code blocks           |
| `$phs-font-size-base`    | `1rem`              | Base font size        |
| `$phs-font-size-min`     | `16px`              | Accessibility minimum |
| `$phs-line-height-base`  | `1.5`               | Standard line height  |

All font sizes must be at least 16px to meet WCAG accessibility
guidelines.

## Layout constraints

| Token                  | Value    | Purpose               |
|------------------------|----------|-----------------------|
| `$phs-max-width`       | `1290px` | Maximum content width |
| `$phs-content-padding` | `16px`   | Content area padding  |

## Accessibility

| Token                 | Value | Purpose                       |
|-----------------------|-------|-------------------------------|
| `$min-contrast-ratio` | `7`   | WCAG AAA contrast requirement |

Most colour combinations used in the theme meet or exceed this ratio.
The link colour is the one deliberate exception. It meets the smaller
4.5 to 1 ratio WCAG AA requires for normal text rather than 7 to 1,
because a shade dark enough to reach 7 to 1 would no longer read as a
blue link. See `$link-color` above.

### What WCAG 2.2 adds

Version 2.2 adds new success criteria on top of 2.1. Five of them bear
on a dashboard built with this package.

- **Target size** (a clickable or tappable area needs to be at least 24
  by 24 pixels). Two of the package’s own components declare a size for
  this reason. A tree-select row carries a 2.75rem (44px) minimum height
  and the chevron that opens a branch carries a 2.75rem minimum width,
  both in `inst/sass/components/_inputs.scss`. A footer icon link is a
  flex box around an svg declared 1.5rem (24px) square in
  `inst/sass/components/_footer.scss`, so the target is that 24 by 24
  square. Every other control takes its size from Bootstrap’s own
  form-control sizing rather than from a rule of the package’s.
- **Focus not obscured** (a keyboard-focused element must not end up
  hidden behind content that stays on screen, such as a sticky header)
  matters here because the navigation bar is fixed to the top of the
  viewport. `html { scroll-padding-top: ... }` in
  `inst/sass/phs-base.scss` sums the navbar height, any banner height,
  and a small margin, so a browser scrolling a focused element into view
  stops clear of the fixed bar rather than underneath it. Checked in a
  browser against a running application, where the bar measured 145
  pixels, the page’s scroll padding computed to 161, and moving focus to
  each control on the page in turn left none of them overlapping the
  bar.
- **Dragging movements** (anything operated by a drag gesture needs a
  single-pointer alternative, such as a tap or a click). The one drag
  gesture a reader meets is panning and zooming a
  `phs_chart(engine = "plotly")` chart. Plotly’s own modebar offers the
  same zoom, pan and reset as buttons, which is the single-pointer
  alternative the criterion asks for. An application that adds a drag
  interaction of its own through
  [`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
  would need to supply that alternative itself.
- **Consistent help** and **redundant entry** are about what an
  application asks a reader to do, such as where a help contact sits on
  every page or whether a form asks for the same information more than
  once. Both are decisions for whoever writes the application’s content,
  not something the framework settles on their behalf.

## Using tokens in R code

### Accessing the current theme mode

``` r
# In a phs_custom() server function:
phs_custom(
  ui = shiny::plotOutput("my_plot"),
  server = function(input, output, session) {
    output$my_plot <- shiny::renderPlot({
      mode <- phs_get_theme_mode(input)
      bg <- if (mode == "dark") "#1a1a2e" else "#ffffff"
      fg <- if (mode == "dark") "#e8e8e8" else "#333333"
      plot(1:10, col = fg, bg = bg, pch = 19)
    })
  }
)
```

### Using theme-aware images

``` r
phs_theme_aware_img(
  asset_light = "logo-light.png",
  asset_dark = "logo-dark.png",
  alt = "Organisation logo"
)
```

The `src` attribute is automatically updated by JavaScript when the
theme mode changes.

## Bootstrap palette aliasing

Every named Bootstrap colour is re-mapped onto a PHS token so any
Bootstrap utility class an app uses inherits PHS colours automatically
(and meets AAA contrast). The alias table lives in
`inst/sass/phs-base.scss`:

| Bootstrap variable | PHS token        | Notes                                        |
|--------------------|------------------|----------------------------------------------|
| `$primary`         | `$phs-purple`    | Brand primary                                |
| `$secondary`       | `$phs-magenta`   | Brand secondary                              |
| `$success`         | `$phs-green`     |                                              |
| `$info`            | `$phs-teal`      |                                              |
| `$warning`         | `$phs-amber`     | PHS-only token reserved for the warning role |
| `$danger`          | `$phs-rust`      |                                              |
| `$light`           | `$grey-light`    |                                              |
| `$dark`            | `$phs-dark-grey` |                                              |
| `$blue`            | `$phs-blue`      |                                              |
| `$indigo`          | `$phs-indigo`    | Companion to brand purple in Spark gradient  |
| `$purple`          | `$phs-purple`    |                                              |
| `$pink`            | `$phs-magenta`   |                                              |
| `$red`             | `$phs-rust`      |                                              |
| `$orange`          | `$phs-amber`     |                                              |
| `$yellow`          | `$phs-amber`     | PHS palette has no distinct yellow           |
| `$green`           | `$phs-green`     |                                              |
| `$teal`            | `$phs-teal`      |                                              |
| `$cyan`            | `$phs-teal`      | PHS palette has no distinct cyan             |
| `$gray`            | `$grey-dark`     |                                              |
| `$black`           | `$phs-ink`       | Spark deep ink                               |
| `$white`           | `#ffffff`        | Reserved literal                             |

The plain hex on `$white` is deliberate — it’s “literally white”, not
the theme background. Inverted-text contexts (e.g. white text on purple
buttons) use the `--phs-color-on-primary` CSS custom property which can
be themed independently in dark mode.

The alias is what stops `bslib::color_contrast_warnings` from
complaining. See
[`vignette("component-overrides")`](https://code.publichealthscotland.scot/phsshiny/articles/component-overrides.md)
and
[`vignette("dev-mode")`](https://code.publichealthscotland.scot/phsshiny/articles/dev-mode.md)
for details.

## Adding or modifying tokens

1.  Edit the SCSS source in `inst/sass/phs-brand.scss`.
2.  If adding new CSS custom properties, add them to both light and dark
    sections in `inst/sass/phs-theme-modes.scss`.
3.  Run `phsshiny:::generate_brand_yaml()` to update the YAML fallback.
    It is internal, so it needs the three-colons.
4.  Test with both example apps in light and dark modes.
5.  Verify colour contrast with accessibility tools.
