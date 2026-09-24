# JavaScript API reference

## Overview

phsshiny includes client-side JavaScript for theme mode management and
URL routing. These scripts run entirely in the browser with zero server
overhead. You can interact with them via the public API documented here.

## Theme mode API: `window.PHSThemeMode`

The `PHSThemeMode` object is available globally and controls
light/dark/auto theme switching.

### Methods

#### `PHSThemeMode.getMode()`

Returns the current theme mode as applied to the document.

``` js
PHSThemeMode.getMode();
// Returns: "light" | "dark"
```

Note: This returns the *resolved* mode. If the user selected “auto” and
their system preference is dark, this returns `"dark"`.

#### `PHSThemeMode.getResolvedTheme()`

Returns the effective visual theme.

``` js
PHSThemeMode.getResolvedTheme();
// Returns: "light" | "dark"
```

This reads the `data-phs-resolved-theme` attribute on the `<html>`
element, which is the single source of truth for the current visual
theme.

#### `PHSThemeMode.setMode(mode)`

Sets the theme mode. Accepts `"light"`, `"dark"`, or `"auto"`.

``` js
PHSThemeMode.setMode("dark");
```

This method:

1.  Resolves the effective theme (`"auto"` checks system preference)
2.  Sets `data-bs-theme` on the `<html>` element
3.  Sets `data-phs-resolved-theme` on the `<html>` element
4.  Updates `color-scheme` CSS property
5.  Persists the choice to `localStorage`
6.  Syncs all theme selector radio buttons
7.  Updates theme-aware image sources

#### `PHSThemeMode.toggle()`

Cycles through modes: `light` → `dark` → `auto` and then back to
`light`.

``` js
PHSThemeMode.toggle();
```

#### `PHSThemeMode.updateThemeAwareAssets()`

Manually triggers an update of theme-aware images. Called automatically
by `setMode()`, but useful if you add theme-aware images dynamically.

``` js
PHSThemeMode.updateThemeAwareAssets();
```

### Storage

The user’s theme preference is stored in `localStorage` under the key
`"phs-theme-mode"`. Valid values: `"light"`, `"dark"`, `"auto"`. If the
stored value is invalid, it defaults to `"light"`.

### DOM attributes

The theme system sets these attributes on `document.documentElement`:

| Attribute                 | Values               | Purpose                     |
|---------------------------|----------------------|-----------------------------|
| `data-bs-theme`           | `"light"` / `"dark"` | Bootstrap 5 theme switching |
| `data-phs-resolved-theme` | `"light"` / `"dark"` | Single source of truth      |
| `style.colorScheme`       | `"light"` / `"dark"` | Browser UI hints            |

### Using from R

In a
[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
server function, read the theme mode reactively using
[`phs_get_theme_mode()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_get_theme_mode.md):

``` r
phs_custom(
  ui = shiny::plotOutput("themed_plot"),
  server = function(input, output, session) {
    output$themed_plot <- shiny::renderPlot({
      mode <- phs_get_theme_mode(input)
      bg <- if (mode == "dark") "#1a1a2e" else "#ffffff"
      fg <- if (mode == "dark") "#e8e8e8" else "#333333"
      par(bg = bg, fg = fg, col.axis = fg, col.lab = fg)
      plot(1:10, pch = 19, col = fg, main = "Themed Plot")
    })
  }
)
```

`phs_get_theme_mode(input)` reads the Shiny input value that is synced
from the client-side theme state.

## Theme-aware images

Images can automatically switch sources based on the active theme. This
is required for things like the PHS logo, with the full-colour version
only suitable for presentation on a white background. A theme-aware
image allows an alternative, like the all-white version of the logo, to
be available.

### HTML attributes

| Attribute              | Required | Purpose                   |
|------------------------|----------|---------------------------|
| `data-phs-asset-light` | Yes      | Image path for light mode |
| `data-phs-asset-dark`  | No       | Image path for dark mode  |

If `data-phs-asset-dark` is not set, the light path is used for all
themes.

### From R

``` r
phs_theme_aware_img(
  light_src = "www/img/logo-light.png",
  dark_src = "www/img/logo-dark.png",
  alt = "Organisation logo",
  width = "200px"
)
```

### From HTML

``` html
<img
  src="img/logo-light.png"
  data-phs-asset-light="img/logo-light.png"
  data-phs-asset-dark="img/logo-dark.png"
  alt="Organisation logo"
/>
```

The `src` attribute is updated by `updateThemeAwareAssets()` whenever
the theme mode changes.

### Dynamic images

If you add theme-aware images to the DOM after page load (e.g., in a
Shiny render function), call the update manually:

``` js
// After adding new img elements with data-phs-asset-* attributes
PHSThemeMode.updateThemeAwareAssets();
```

## URL router

The router syncs the browser URL hash with the active navbar tab. No
configuration needed — it activates automatically.

### URL format

| URL                     | Active page           |
|-------------------------|-----------------------|
| `/#/`                   | Default (first) tab   |
| `/#/about-data`         | “About the data” page |
| `/#/topic-page/group-a` | Topic child page      |

### Deep linking

Users can share URLs with hash fragments. At document-ready, before
Shiny starts, `activateEntryTab()` activates the page named in the hash
by moving the active state onto that page’s navbar link and its own
pane, so only that page’s outputs compute in Shiny’s first round trip.
Once connected, the router sends the route parameters (the part of the
address after `?`, the query string) as the `phs-route-params` input,
and scrolls to a section anchor if the hash carries one. The server
reads the same hash from `session$clientData$url_hash_initial`, resolves
it with
[`resolve_entry_page()`](https://code.publichealthscotland.scot/phsshiny/reference/resolve_entry_page.md),
and calls
[`bslib::nav_select()`](https://rstudio.github.io/bslib/reference/nav_select.html)
only if the tab the browser reports differs. `phs-nav-goto` carries a
page id for an internal link,
[`phs_navigate()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_navigate.md),
and the browser’s back and forward buttons.

### Browser history

Back and forward buttons work via `popstate` event handling. Each tab
change pushes a new history entry (using `history.pushState`), so the
browser back button returns to the previous tab.

### Programmatic navigation from R

Use
[`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md)
to create navigation links:

``` r
# Anywhere a descriptor accepts UI
phs_internal_link("About this data", target_id = "about-data")
```

The link carries a `data-phs-link-to` attribute that the router reads on
click. Plain markdown in a
[`phs_text()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_text.md)
block cannot create one, so route internal navigation through
[`phs_internal_link()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_internal_link.md).

From server code:

``` r
# Navigate programmatically
bslib::nav_select("phs-nav", selected = "about-data", session = session)
```

### Constants

The router uses constants defined in both R and JavaScript:

| Constant         | R (`route_constants.R`) | JS               | Value            |
|------------------|-------------------------|------------------|------------------|
| Nav element ID   | `NAV_ID`                | `NAV_ID`         | `"phs-nav"`      |
| Navigation input | `NAV_GOTO_INPUT`        | `NAV_GOTO_INPUT` | `"phs-nav-goto"` |

## Chart tabs

For charts with data tabs, DataTables cannot measure column widths while
its table sits inside a hidden tab pane, so a delegated event handler
adjusts the columns each time a tab is shown.

**Key file:** `inst/www/js/phs-chart-tabs.js`

### How it works

On `shown.bs.tab` events, the handler finds any `table.dataTable` inside
the pane that was just shown and calls
`DataTable.columns.adjust().draw(false)` on it.

This uses event delegation — a single listener on `document` handles all
chart instances. No per-instance JavaScript is injected.

A chart’s single Download button opens the shared download dialog
(`inst/www/js/phs-export-dialog.js`), which offers the image and the
data whichever tab is showing.

## Download dialog

Every chart and table with `download = TRUE` gets one Download button,
and every app with at least one of those buttons gets one shared dialog.
The button carries what the dialog needs as data attributes, and the
dialog talks to the server through one Shiny input and one custom
message.

**Key file:** `inst/www/js/phs-export-dialog.js`

### The Download button

The button
[`build_export_button()`](https://code.publichealthscotland.scot/phsshiny/reference/build_export_button.md)
builds carries these attributes, read by the dialog when it opens:

| Attribute                                                                       | Holds                                                                        |
|---------------------------------------------------------------------------------|------------------------------------------------------------------------------|
| `data-phs-export`                                                               | The component’s namespaced id, sent back as `component` in a prepare request |
| `data-phs-export-kind`                                                          | `"chart"` or `"table"`                                                       |
| `data-phs-export-engine`                                                        | The chart’s rendering engine, `"plotly"` for a plotly chart                  |
| `data-phs-export-stem`                                                          | The file name stem, before the date stamp and extension                      |
| `data-phs-export-title` / `data-phs-export-subtitle` / `data-phs-export-source` | Shown in the dialog title and drawn into an annotated image                  |
| `data-phs-export-alt`                                                           | The chart’s alt text, used as the preview image’s own alt text               |
| `data-phs-export-all-rows`                                                      | `"true"` when the “All rows” choice should be offered                        |
| `data-phs-export-svg`                                                           | `"true"` when the server can draw SVG for this chart                         |

### Preparing a file

A plotly image is drawn in the browser and never reaches the server.
Everything else, an image from a static chart, a table’s CSV or Excel
file, goes through one round trip:

1.  The dialog sends the reader’s settings as the `phs_export_prepare`
    input: `request_id`, `component` (the button’s `data-phs-export`
    value) and `settings` (what, format, size, rows and file name).
2.  The server checks the settings, writes the file, and replies with
    the `phs-export-ready` custom message: the same `request_id`, `ok`,
    and either a `message` explaining a refusal or the file’s name, row
    count and a preview.
3.  Once `ok` is `TRUE`, the dialog fetches the file through the
    component’s hidden download link and shows the preview.

The `request_id` exists because a reader can change a setting before an
earlier request has replied. Only a reply whose `request_id` matches the
most recent request is used.

## Custom event integration

### Listening for theme changes

To respond to theme mode changes in custom JavaScript:

``` js
// Option 1: Watch the data-bs-theme attribute
const observer = new MutationObserver(function(mutations) {
  mutations.forEach(function(mutation) {
    if (mutation.attributeName === "data-bs-theme") {
      const theme = document.documentElement.getAttribute("data-bs-theme");
      console.log("Theme changed to:", theme);
      // Update your custom components
    }
  });
});

observer.observe(document.documentElement, {
  attributes: true,
  attributeFilter: ["data-bs-theme"]
});
```

``` js
// Option 2: Check on demand
const isDark = PHSThemeMode.getResolvedTheme() === "dark";
```

### Listening for page navigation

``` js
// Watch for hash changes
window.addEventListener("popstate", function() {
  const page = window.location.hash.substring(1);
  console.log("Navigated to:", page || "home");
});

// Or watch Shiny input changes
$(document).on("shiny:inputchanged", function(event) {
  if (event.name === "phs-nav") {
    console.log("Tab changed to:", event.value);
  }
});
```

## File reference

| File                               | Purpose                                                     |
|------------------------------------|-------------------------------------------------------------|
| `inst/www/js/phs-theme-mode.js`    | Theme mode management, asset switching                      |
| `inst/www/js/phs-router.js`        | URL hash routing, deep linking                              |
| `inst/www/js/phs-chart-tabs.js`    | Adjusts DataTables columns when a chart’s Data tab is shown |
| `inst/www/js/phs-export-dialog.js` | The shared download dialog for every chart and table        |
| `R/phs_theme_mode.R`               | R-side theme mode functions                                 |
| `R/route_constants.R`              | Shared navigation constants                                 |
