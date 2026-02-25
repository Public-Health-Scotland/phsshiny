/**
 * PHS Theme Mode - Light, Dark, Auto
 *
 * Handles theme mode switching for PHS Shiny apps. No server code required;
 * preference is stored in the browser and applied via data-bs-theme.
 *
 * Single source of truth for resolved theme: data-phs-resolved-theme
 * ("light" or "dark") is set on document.documentElement in setMode().
 *
 * Theme selectors: Overlay and More dropdown each have their own radio name
 * (phs_theme_mode, phs_theme_mode_more) so each forms a separate group of 3.
 * syncRadioButtons() finds every .phs-theme-mode-selector and sets the matching
 * value checked in each, so all instances show the same selection.
 *
 * Theme-aware images: img elements with data-phs-asset-light (and optionally
 * data-phs-asset-dark) have their src updated from the resolved theme.
 */

(function () {
  "use strict";
  const STORAGE_KEY = "phs-theme-mode";
  const RESOLVED_THEME_ATTR = "data-phs-resolved-theme";
  const VALID_MODES = ["light", "dark", "auto"];

  /**
   * Resolve theme for from single source of truth set by setMode().
   */
  function getResolvedTheme() {
    const theme = document.documentElement.getAttribute("data-bs-theme");
    return theme === "dark" ? "dark" : "light";
  }

  /**
   * Apply the theme mode to the document.
   */
  function setMode(mode) {
    const html = document.documentElement;

    if (!VALID_MODES.includes(mode)) {
      mode = "light";
    }

    html.removeAttribute("data-phs-contrast");

    var resolved = mode === "light" ? "light" : mode === "dark" ? "dark" : (window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light");
    html.setAttribute("data-bs-theme", resolved);
    html.style.colorScheme = resolved;
    html.setAttribute(RESOLVED_THEME_ATTR, resolved);

    localStorage.setItem(STORAGE_KEY, mode);
    // syncRadioButtons(mode);
    updateThemeAwareAssets();
  }

  /**
   * Updates checked state for all theme selector instances.
   */
  // function syncRadioButtons(mode) {
  //   const containers = document.querySelectorAll(".phs-theme-mode-selector");
  //   for (let i = 0; i < containers.length; i++) {
  //     const radio = containers[i].querySelector(
  //       "input[type=\"radio\"][value=\"" + mode + "\"]"
  //     );
  //     if (radio && !radio.checked) radio.checked = true;
  //   }
  // }

  function getStoredMode() {
    const stored = localStorage.getItem(STORAGE_KEY);
    if (stored && VALID_MODES.includes(stored)) {
      return stored;
    }
    return "light";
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
        e.target.closest(".phs-theme-mode-selector")
      ) {
        setMode(e.target.value);
      }
    });
  }

  // Sync status for dropdowns that contain the theme selector.
  // Bootstrap 5 fires shown.bs.dropdown on the toggle;
  //    the selector is in the menu (sibling), so use closest(.dropdown).
  function setupDropdownSync() {
    document.addEventListener("shown.bs.dropdown", function (e) {
      const dropdown = e.target.closest && e.target.closest(".dropdown");
      if (dropdown && dropdown.querySelector(".phs-theme-mode-selector")) {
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
      // Deferred sync for dynamic content that may add selectors after load
      setTimeout(runSyncAndAssets, 100);
    }

    if (document.readyState === "loading") {
      document.addEventListener("DOMContentLoaded", setup);
    } else {
      setup();
    }
  }

  // Public API - PHSThemeMode (primary name)
  window.PHSThemeMode = {
    getMode: function () {
      const theme = document.documentElement.getAttribute("data-bs-theme");
      if (theme === "dark") return "dark";
      if (theme === "light") return "light";
      return "light";
    },

    getResolvedTheme: getResolvedTheme,
    updateThemeAwareAssets: updateThemeAwareAssets,
    setMode: setMode,

    toggle: function () {
      const modes = ["light", "dark", "auto"];
      const current = getStoredMode();
      const nextIndex = (modes.indexOf(current) + 1) % modes.length;
      setMode(modes[nextIndex]);
    },
  };

  init();
})();
