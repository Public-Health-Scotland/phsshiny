/**
 * PHS Theme Mode - Light, Dark, Auto
 *
 * Handles theme mode switching for PHS Shiny apps. No server code required;
 * preference is stored in the browser and applied via data-bs-theme.
 *
 * Single source of truth for resolved theme: data-phs-resolved-theme
 * ("light" or "dark") is set on document.documentElement in setMode().
 * All consumers read this attribute instead of recalculating from
 * data-bs-theme and prefers-color-scheme.
 *
 * Theme selectors: Overlay and More dropdown each have their own radio name
 * (phs_color_mode, phs_color_mode_more) so each forms a separate group of 3.
 * syncRadioButtons() finds every .phs-color-mode-selector and sets the matching
 * value checked in each, so all instances show the same selection.
 *
 * Only two styling modes: light and dark. Auto detects from the browser
 * (prefers-color-scheme) and activates that same styling.
 *
 * Theme-aware images: img elements with data-phs-asset-light (and optionally
 * data-phs-asset-dark) have their src updated from the resolved theme.
 */

(function () {
  "use strict";

  const STORAGE_KEY = "phs-color-mode";
  const RESOLVED_THEME_ATTR = "data-phs-resolved-theme";
  const VALID_MODES = ["light", "dark", "auto"];

  /**
   * Resolve effective theme for display (light or dark).
   * Reads the single source of truth set by setMode().
   */
  function getResolvedTheme() {
    const theme = document.documentElement.getAttribute(RESOLVED_THEME_ATTR);
    return theme === "dark" ? "dark" : "light";
  }

  /**
   * Apply the color mode to the document.
   * Only two styling modes: light and dark. Auto detects from the browser
   * and activates the same light/dark styling (sets data-bs-theme to
   * resolved value).
   */
  function setMode(mode) {
    const html = document.documentElement;

    if (!VALID_MODES.includes(mode)) {
      mode = "auto";
    }

    html.removeAttribute("data-phs-contrast");

    var resolved = mode === "light" ? "light" : mode === "dark" ? "dark" : (window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");
    html.setAttribute("data-bs-theme", resolved);
    html.style.colorScheme = resolved;
    html.setAttribute(RESOLVED_THEME_ATTR, resolved);

    localStorage.setItem(STORAGE_KEY, mode);
    syncRadioButtons(mode);
    updateThemeAwareAssets();
  }

  /**
   * Single place that updates checked state for all theme selector instances.
   * Each instance is a .phs-color-mode-selector with 3 radios (light/dark/auto).
   * We set the radio matching current mode in each instance so overlay and More
   * (and any future instance) all show the same selection.
   */
  function syncRadioButtons(mode) {
    const containers = document.querySelectorAll(".phs-color-mode-selector");
    for (let i = 0; i < containers.length; i++) {
      const radio = containers[i].querySelector(
        "input[type=\"radio\"][value=\"" + mode + "\"]"
      );
      if (radio && !radio.checked) radio.checked = true;
    }
  }

  function getStoredMode() {
    const stored = localStorage.getItem(STORAGE_KEY);
    if (stored && VALID_MODES.includes(stored)) {
      return stored;
    }
    return "auto";
  }

  /**
   * Update src of theme-aware images from data-phs-resolved-theme.
   * Uses data-phs-asset-light (required) and data-phs-asset-dark (optional).
   * If data-phs-asset-dark is missing, light path is used for all themes.
   */
  function updateThemeAwareAssets() {
    const resolved = getResolvedTheme();
    const isDark = resolved === "dark";
    const images = document.querySelectorAll("img[data-phs-asset-light]");
    images.forEach(function (img) {
      const lightPath = img.getAttribute("data-phs-asset-light");
      if (!lightPath) return;
      const darkPath = img.getAttribute("data-phs-asset-dark");
      const src = isDark && darkPath ? darkPath : lightPath;
      img.setAttribute("src", src);
    });
  }

  function setupSegmentedControl() {
    document.addEventListener("change", function (e) {
      if (
        e.target.type === "radio" &&
        e.target.closest &&
        e.target.closest(".phs-color-mode-selector")
      ) {
        setMode(e.target.value);
      }
    });
  }

  // When a dropdown that contains the theme selector is shown, sync so it shows current selection.
  // Bootstrap 5 fires shown.bs.dropdown on the toggle; the selector is in the menu (sibling), so use closest(.dropdown).
  function setupDropdownSync() {
    document.addEventListener("shown.bs.dropdown", function (e) {
      const dropdown = e.target.closest && e.target.closest(".dropdown");
      if (dropdown && dropdown.querySelector(".phs-color-mode-selector")) {
        syncRadioButtons(getStoredMode());
      }
    });
  }

  function runSyncAndAssets() {
    syncRadioButtons(getStoredMode());
    updateThemeAwareAssets();
  }

  function init() {
    const mode = getStoredMode();
    setMode(mode);

    function setup() {
      setupSegmentedControl();
      setupDropdownSync();
      runSyncAndAssets();
      // Deferred sync for Shiny/dynamic content that may add selectors after load
      setTimeout(runSyncAndAssets, 100);
    }

    if (document.readyState === "loading") {
      document.addEventListener("DOMContentLoaded", setup);
    } else {
      setup();
    }
  }

  window.PHSColorMode = {
    getMode: function () {
      const theme = document.documentElement.getAttribute("data-bs-theme");
      if (theme === "dark") return "dark";
      if (theme === "light") return "light";
      return "auto";
    },

    getResolvedTheme: getResolvedTheme,
    updateThemeAwareAssets: updateThemeAwareAssets,
    setMode: setMode,

    toggle: function () {
      const modes = ["light", "dark", "auto"];
      const current = this.getMode();
      const nextIndex = (modes.indexOf(current) + 1) % modes.length;
      setMode(modes[nextIndex]);
    },
  };

  init();
})();
