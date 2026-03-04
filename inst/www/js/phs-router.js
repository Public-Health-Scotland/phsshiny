/**
 * PHS Router - URL Hash Navigation
 *
 * URL format: /#page-id
 *
 * The hash fragment contains the page identifier for deep linking
 * and bookmarkable navigation. This keeps everything client-side
 * and avoids conflicts with Shiny's server-side query string handling.
 *
 * - On page navigation, the hash updates to #page-id
 * - On deep link, the page is restored from the hash
 * - The default (home) tab uses a clean URL with no hash
 *
 * DOM structure (bslib 0.9+ / Bootstrap 5):
 *   <ul id="phs-nav" class="shiny-tab-input">
 *     <li class="nav-item"><a class="nav-link active" data-value="home">Home</a></li>
 *     <li class="nav-item"><a class="nav-link" data-value="page-one">Page One</a></li>
 *   </ul>
 */

(function () {
  "use strict";

  var NAV_ID = "phs-nav";
  var NAV_GOTO_INPUT = "phs-nav-goto";

  // The default tab (first tab shown on load). Set once during init.
  var defaultTab = null;

  // Flag to suppress hash updates during programmatic navigation
  var suppressHashUpdate = false;

  // Flag to suppress focus movement for the initial URL hash restore.
  // Set to true before navigateToHash() is called on page load so that
  // phs-navbar.js does not move focus to the H1 before the user has interacted.
  // Exposed on window so phs-navbar.js can read and reset it.
  // Back/forward button navigation does NOT set this flag — it is user-initiated.
  window.__phsSuppressFocusMove = false;

  // =========================================================================
  // Hash parsing and building
  // =========================================================================

  /**
   * Parse the hash fragment into a page ID.
   * Hash format: #page-id
   * Returns the page ID string, or "" if no hash.
   */
  function parseHash() {
    var h = window.location.hash;
    if (!h || h === "#") return "";

    // Remove leading # and decode
    return decodeURIComponent(h.substring(1));
  }

  // =========================================================================
  // URL updates
  // =========================================================================

  /**
   * Update the URL hash for page navigation.
   */
  function setHashForPage(pageId) {
    if (!pageId || suppressHashUpdate) return;

    var newUrl;
    if (pageId === defaultTab) {
      // Default tab: clean URL
      newUrl = window.location.pathname;
    } else {
      newUrl = window.location.pathname + "#" + pageId;
    }

    if (window.location.pathname + window.location.hash !== newUrl) {
      history.pushState(null, "", newUrl);
    }
  }

  // =========================================================================
  // Navigation
  // =========================================================================

  function getActiveTab() {
    var nav = document.getElementById(NAV_ID);
    if (!nav) return null;
    var active = nav.querySelector("a.active[data-value]");
    return active ? active.getAttribute("data-value") : null;
  }

  /**
   * Navigate to the page from the hash.
   */
  function navigateToHash() {
    var pageId = parseHash();
    if (typeof Shiny === "undefined" || !Shiny.setInputValue) return;

    if (pageId) {
      Shiny.setInputValue(NAV_GOTO_INPUT, pageId, { priority: "event" });
    } else if (defaultTab) {
      Shiny.setInputValue(NAV_GOTO_INPUT, defaultTab, { priority: "event" });
    }
  }

  // =========================================================================
  // Event listeners
  // =========================================================================

  /**
   * Update the skip-to-main link href to target the active page's main element.
   * Each page's <main> has a unique ID: main-content-{page_id}
   */
  function updateSkipLink(pageId) {
    var skipLink = document.querySelector('.skip-to-main');
    if (skipLink && pageId) {
      skipLink.setAttribute('href', '#main-content-' + pageId);
    }
  }

  /**
   * Toggle the persistent app header between home and non-home states.
   * The --home modifier class shows the subtitle and date (home page only).
   * The data-home-tab attribute on the header element stores the home page ID.
   */
  function updateHeaderForPage(pageId) {
    var header = document.querySelector('.phs-app-header');
    if (!header) return;
    var homeTabId = header.getAttribute('data-home-tab') || 'home';
    if (pageId === homeTabId) {
      header.classList.add('phs-app-header--home');
    } else {
      header.classList.remove('phs-app-header--home');
    }
  }

  function observeNavChanges() {
    $(document).on("shiny:inputchanged", function (event) {
      if (event.name === NAV_ID) {
        setHashForPage(event.value);
        updateSkipLink(event.value);
        updateHeaderForPage(event.value);
        // Focus management is handled in phs-navbar.js, triggered from the click
        // listener and shown.bs.tab listener — not here. Calling it on every
        // shiny:inputchanged would move focus on the initial binding event and on
        // URL hash restore, both of which are not user-initiated navigation.
      }
    });
  }

  // Handle browser back / forward buttons
  window.addEventListener("popstate", function () {
    navigateToHash();
  });

  // Initialise once Shiny is connected
  $(document).on("shiny:connected", function () {
    defaultTab = getActiveTab();
    observeNavChanges();

    // Set initial skip link and header state for the active page
    updateSkipLink(defaultTab);
    updateHeaderForPage(defaultTab);

    // If the URL already has a hash, navigate to that page.
    // Suppress focus movement for this initial hash restore — it is a URL
    // state restoration, not a user navigation. phs-navbar.js reads and
    // resets window.__phsSuppressFocusMove inside moveFocusToActivePage().
    if (parseHash()) {
      window.__phsSuppressFocusMove = true;
      setTimeout(function () {
        navigateToHash();
      }, 100);
    }
  });
})();
