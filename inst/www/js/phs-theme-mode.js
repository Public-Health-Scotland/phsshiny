/**
 * PHS Theme Mode - Light, Dark, Auto
 *
 * Handles theme mode switching for PHS Shiny apps. No server code required;
 * preference is stored in the browser and applied via data-bs-theme.
 *
 * Single source of truth for resolved theme: data-phs-resolved-theme
 * ("light" or "dark") is set on document.documentElement in setMode().
 *
 * Theme selectors: Each .phs-theme-mode-selector contains a toggle button
 * that reveals a .phs-theme-options panel with three role="menuitemradio"
 * buttons. syncThemeButtons() sets aria-checked on the active option;
 * syncThemeCurrentLabel() updates the label text on the toggle button.
 *
 * The More dropdown stays open while the theme selector is used. Bootstrap
 * 5.3 uses composedPath() to detect inside-menu clicks (stopPropagation is
 * ineffective). A pointerdown capture listener sets a preventNextDropdownHide
 * flag; a hide.bs.dropdown listener calls e.preventDefault() when that flag
 * is set, using Bootstrap's documented cancelable event to veto the hide.
 *
 * All selector instances stay in sync because setMode() calls both sync
 * functions after every mode change.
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
   * Resolve theme from single source of truth set by setMode().
   */
  function getResolvedTheme() {
    const theme = document.documentElement.getAttribute(RESOLVED_THEME_ATTR);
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
    syncThemeButtons(mode);
    syncThemeCurrentLabel(mode);
    updateThemeAwareAssets();
  }

  /**
   * Updates aria-checked on all theme option button instances.
   * Sets aria-checked="true" on the button matching `mode`,
   * aria-checked="false" on all others. Called after every setMode().
   */
  function syncThemeButtons(mode) {
    var buttons = document.querySelectorAll(
      ".phs-theme-mode-selector button[data-phs-theme-value]"
    );
    for (var i = 0; i < buttons.length; i++) {
      buttons[i].setAttribute(
        "aria-checked",
        buttons[i].getAttribute("data-phs-theme-value") === mode ? "true" : "false"
      );
    }
  }

  /**
   * Updates the current-mode label on all toggle buttons (e.g. "Light").
   * Also updates aria-label so screen readers announce the current mode
   * without having to open the sub-panel (e.g. "Theme mode selection
   * control, currently Dark, button, collapsed").
   * Called after every setMode() so all selector instances stay in sync.
   */
  function syncThemeCurrentLabel(mode) {
    var labels = { light: "Light", dark: "Dark", auto: "Auto" };
    var text = labels[mode] || "Light";
    // Update visible label text for sighted users
    document.querySelectorAll(".phs-theme-current-label").forEach(function (el) {
      el.textContent = text;
    });
    // Update accessible name so screen readers announce the current mode.
    // The base label "Theme mode selection control, currently Light" is set in R;
    // this keeps it accurate after every user-initiated mode change.
    document.querySelectorAll("button[data-phs-theme-toggle]").forEach(function (btn) {
      btn.setAttribute(
        "aria-label",
        "Theme mode selection control, currently " + text
      );
    });
  }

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

  /**
   * Initialise all .phs-theme-mode-selector instances found in the DOM.
   * Safe to call multiple times — data flags prevent duplicate listeners.
   *
   * Bootstrap 5.3 uses event.composedPath() to detect inside-menu clicks,
   * making stopPropagation() ineffective for preventing dropdown closure.
   * The real fix is in setupDropdownListeners() via hide.bs.dropdown
   * cancellation — no stopPropagation() needed here.
   *
   * Option buttons: the More dropdown deliberately stays open after a theme
   * is selected so users can compare themes without reopening the menu.
   */
  function setupThemeSelectors() {
    // Toggle buttons
    document.querySelectorAll(
      ".phs-theme-mode-selector button[data-phs-theme-toggle]"
    ).forEach(function (toggle) {
      if (toggle.dataset.phsToggleInit) return;
      toggle.dataset.phsToggleInit = "1";
      toggle.addEventListener("click", function () {
        var panelId = toggle.getAttribute("aria-controls");
        var panel = panelId && document.getElementById(panelId);
        if (!panel) return;
        var isOpen = !panel.classList.contains("d-none");
        if (isOpen) {
          panel.classList.add("d-none");
          toggle.setAttribute("aria-expanded", "false");
        } else {
          panel.classList.remove("d-none");
          toggle.setAttribute("aria-expanded", "true");
          // Move focus to first option for keyboard users
          var first = panel.querySelector("button[data-phs-theme-value]");
          if (first) first.focus();
        }
      });
    });

    // Option buttons — direct listeners avoid delegated-listener race.
    // The More dropdown intentionally stays open after selection (no panel
    // collapse here) so users can try a different theme immediately.
    document.querySelectorAll(
      ".phs-theme-mode-selector button[data-phs-theme-value]"
    ).forEach(function (btn) {
      if (btn.dataset.phsThemeListener) return;
      btn.dataset.phsThemeListener = "1";
      btn.addEventListener("click", function () {
        setMode(btn.getAttribute("data-phs-theme-value"));
        // Panel stays open so the user can compare and change again easily.
        // The panel collapses automatically when the More dropdown closes
        // (hidden.bs.dropdown handler in setupDropdownListeners).
      });
    });
  }

  /**
   * Document-level Bootstrap dropdown event handlers.
   * Called once from setup() — not re-entrant.
   *
   * pointerdown (capture): Sets preventNextDropdownHide flag when the click
   *   originates inside a .phs-theme-mode-selector element.
   * hide.bs.dropdown (cancelable): Calls e.preventDefault() when the flag is
   *   set and the dropdown contains a theme selector — Bootstrap then skips
   *   the hide entirely. Uses Bootstrap's public event API; does not touch
   *   private _config properties or require getInstance().
   * shown.bs.dropdown: sync labels + re-init (handles Shiny late-rendering).
   * hidden.bs.dropdown: collapse any open options panels.
   */
  function setupDropdownListeners() {
    // Bootstrap 5.3 _clearMenus uses event.composedPath() to detect inside
    // clicks, making stopPropagation() ineffective. The correct fix is to
    // cancel hide.bs.dropdown (Bootstrap's documented cancelable event) when
    // the click came from a theme-selector element. A pointerdown capture
    // listener sets the flag before the click event — and therefore before
    // Bootstrap fires hide.bs.dropdown — so the timing is reliable.
    // This approach avoids private _config property access and does not
    // require bootstrap.Dropdown.getInstance(), which bslib may not expose.
    var preventNextDropdownHide = false;

    document.addEventListener("pointerdown", function (e) {
      preventNextDropdownHide = !!e.target.closest(".phs-theme-mode-selector");
    }, true);

    // Keyboard path: Enter/Space synthesise a click without a preceding
    // pointerdown, so the flag must also be set here (capture phase, before
    // Bootstrap's _clearMenus runs on the click event).
    document.addEventListener("keydown", function (e) {
      if (e.key === "Enter" || e.key === " ") {
        preventNextDropdownHide = !!e.target.closest(".phs-theme-mode-selector");
      }
    }, true);

    document.addEventListener("hide.bs.dropdown", function (e) {
      if (!preventNextDropdownHide) return;
      var dropdown = e.target.closest && e.target.closest(".dropdown");
      if (!dropdown || !dropdown.querySelector(".phs-theme-mode-selector")) return;
      preventNextDropdownHide = false;
      e.preventDefault();
    });

    document.addEventListener("shown.bs.dropdown", function (e) {
      var dropdown = e.target.closest && e.target.closest(".dropdown");
      if (dropdown && dropdown.querySelector(".phs-theme-mode-selector")) {
        var mode = getStoredMode();
        syncThemeButtons(mode);
        syncThemeCurrentLabel(mode);
        setupThemeSelectors(); // Re-init any late-rendered selectors
      }
    });

    document.addEventListener("hidden.bs.dropdown", function (e) {
      var dropdown = e.target.closest && e.target.closest(".dropdown");
      if (dropdown) {
        // Collapse all open options panels inside this dropdown
        dropdown.querySelectorAll(".phs-theme-options").forEach(function (p) {
          p.classList.add("d-none");
        });
        dropdown.querySelectorAll(
          "button[data-phs-theme-toggle]"
        ).forEach(function (t) {
          t.setAttribute("aria-expanded", "false");
        });
      }
    });
  }

  function runSyncAndAssets() {
    var mode = getStoredMode();
    syncThemeButtons(mode);
    syncThemeCurrentLabel(mode);
    updateThemeAwareAssets();
  }

  function init() {
    const mode = getStoredMode();
    setMode(mode);

    function setup() {
      setupThemeSelectors();
      setupDropdownListeners();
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
