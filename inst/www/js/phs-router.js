/**
 * PHS Router - URL Hash Navigation
 *
 * URL format:
 *   /#          → home (root of the app)
 *   #/page-id   → any other page
 *   #/page-id?key=val  → page with query params
 *
 * The hash fragment contains the page identifier for deep linking
 * and bookmarkable navigation. This keeps everything client-side
 * and avoids conflicts with Shiny's server-side query string handling.
 *
 * - On page navigation, the hash updates to #/page-id (or /# for home)
 * - On deep link, the page is restored from the hash
 * - The home tab uses /# so the URL always contains a hash fragment,
 *   giving a consistent format across all pages. When the app is loaded
 *   with a clean URL (no hash), the URL is normalised to /# via
 *   replaceState — no ghost history entry is created.
 * - Query params are sent to Shiny as input["phs-route-params"] = {query}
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
  var ROUTE_PARAMS_INPUT = "phs-route-params";

  // The default tab (first tab shown on load). Set once during init.
  var defaultTab = null;

  // Flag to suppress hash updates during programmatic navigation
  var suppressHashUpdate = false;

  // The home tab uses /# (bare hash, no path segment).
  // Matches PAGE_ID_HOME = "home" in R/route_constants.R.
  // Using a constant avoids relying on defaultTab, which is captured at
  // shiny:connected and may be null if bslib's tabset binding has not yet
  // run its first DOM mutation.
  var HOME_TAB_ID = "home";

  // Flag to suppress focus movement for the initial URL hash restore.
  // Set to true before navigateToHash() is called on page load so that
  // phs-navbar.js does not move focus to the H1 before the user has interacted.
  // Exposed on window so phs-navbar.js can read and reset it.
  // Back/forward button navigation does NOT set this flag — it is user-initiated.
  window.__phsSuppressFocusMove = false;

  // =========================================================================
  // Hash parsing
  // =========================================================================

  /**
   * Parse the hash fragment.
   * Hash format:
   *   #            → home (pageId = "")
   *   #/page-id    → inner page
   *   #/page-id?k=v → inner page with query params
   *
   * Returns { pageId, query } where pageId is "" and query is {} for
   * no hash, bare # (home), or any hash that doesn't start with #/.
   */
  function parseHash() {
    var h = window.location.hash;
    if (!h || h === "#") return { pageId: "", query: {} };

    // Only handle our #/ format
    if (h.charAt(1) !== "/") return { pageId: "", query: {} };

    // Strip "#/" prefix
    var withoutPrefix = h.substring(2);
    var qIndex = withoutPrefix.indexOf("?");
    var pathPart  = qIndex >= 0 ? withoutPrefix.substring(0, qIndex) : withoutPrefix;
    var queryPart = qIndex >= 0 ? withoutPrefix.substring(qIndex + 1) : "";

    // Parse optional query string
    var query = {};
    if (queryPart) {
      queryPart.split("&").forEach(function (pair) {
        var eqIdx = pair.indexOf("=");
        if (eqIdx > 0) {
          query[decodeURIComponent(pair.substring(0, eqIdx))] =
            decodeURIComponent(pair.substring(eqIdx + 1));
        }
      });
    }

    return {
      pageId: pathPart ? decodeURIComponent(pathPart) : "",
      query:  query
    };
  }

  // =========================================================================
  // URL updates
  // =========================================================================

  /**
   * Update the URL hash for page navigation.
   * Home tab uses /# (no path segment); other pages use #/page-id.
   *
   * On initial load the URL is a clean pathname with no hash. Normalising
   * "/" → "/#" is a URL state correction, not real navigation. We use
   * replaceState in that case so no ghost entry is added to browser history
   * (otherwise the user would need two Back presses to leave the app).
   * For all subsequent navigations — including returning to home from another
   * page — we use pushState so the Back button works as expected.
   */
  function setHashForPage(pageId) {
    if (!pageId || suppressHashUpdate) return;

    var newUrl;
    if (pageId === HOME_TAB_ID) {
      // Home tab: bare hash — signals "root of the app" without a path segment
      newUrl = window.location.pathname + "#";
    } else {
      newUrl = window.location.pathname + "#/" + pageId.split("/").map(encodeURIComponent).join("/");
    }

    if (window.location.pathname + window.location.hash !== newUrl) {
      // No existing hash means we are normalising a clean URL on first load.
      // Use replaceState to avoid creating a ghost history entry.
      if (!window.location.hash) {
        history.replaceState(null, "", newUrl);
      } else {
        history.pushState(null, "", newUrl);
      }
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
   * Navigate to the page from the hash. Also sends route params to Shiny.
   */
  function navigateToHash() {
    var parsed = parseHash();
    if (typeof Shiny === "undefined" || !Shiny.setInputValue) return;

    var pageId = parsed.pageId;
    if (pageId) {
      Shiny.setInputValue(NAV_GOTO_INPUT, pageId, { priority: "event" });
    } else if (defaultTab) {
      Shiny.setInputValue(NAV_GOTO_INPUT, defaultTab, { priority: "event" });
    }

    Shiny.setInputValue(ROUTE_PARAMS_INPUT, {
      params: {},
      query:  parsed.query
    }, { priority: "event" });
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

  /**
   * Replace bslib-generated tab hrefs with human-readable PHS route URLs.
   *
   * bslib generates hrefs like "#tab-3095-3" so Bootstrap can locate the tab
   * pane element. These are meaningless to users: they appear in the browser
   * status bar on hover, break copy-link, and are not accessible names.
   *
   * Bootstrap 5 checks data-bs-target before falling back to href. We move
   * the existing pane ID to data-bs-target (preserving Bootstrap tab switching)
   * then set href to the clean route URL so every affordance that reads href —
   * status bar, copy-link, screen reader link destination — shows the correct
   * address.
   */
  function updateNavHrefs() {
    var nav = document.getElementById(NAV_ID);
    if (!nav) return;
    var links = nav.querySelectorAll("a[data-value]");
    for (var i = 0; i < links.length; i++) {
      var link = links[i];
      // Dropdown toggles open menus — they are not page links.
      if (link.matches(".dropdown-toggle")) continue;
      var pageId = link.getAttribute("data-value");
      if (!pageId) continue;
      // Preserve Bootstrap's pane target in data-bs-target before
      // overwriting href. Only copy once — skip if already set.
      if (!link.hasAttribute("data-bs-target")) {
        var existingHref = link.getAttribute("href");
        if (existingHref && existingHref.charAt(0) === "#") {
          link.setAttribute("data-bs-target", existingHref);
        }
      }
      // Set the human-readable route URL on href.
      var routeHash = pageId === HOME_TAB_ID
        ? "#"
        : "#/" + pageId.split("/").map(encodeURIComponent).join("/");
      link.setAttribute("href", routeHash);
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

  /**
   * Update the URL hash immediately when the user clicks a nav link.
   *
   * Belt-and-suspenders alongside observeNavChanges(): fires synchronously on
   * click without going through Shiny's async event system. The second call
   * from shiny:inputchanged is a no-op (URL is already correct).
   */
  function observeNavClicks() {
    document.addEventListener("click", function (e) {
      var link = e.target.closest("#" + NAV_ID + " a[data-value]");
      // Dropdown toggles open the menu — they do not navigate to a page.
      if (!link || link.matches(".dropdown-toggle")) return;
      setHashForPage(link.getAttribute("data-value"));
    });
  }

  // Handle browser back / forward buttons
  window.addEventListener("popstate", function () {
    navigateToHash();
  });

  // Register programmatic navigation handlers for phs_navigate() / phs_navigate_back().
  // Guarded by window.Shiny to match the pattern in phs-form-validation.js and avoid
  // a ReferenceError if this script evaluates before Shiny defines window.Shiny.
  if (window.Shiny) {
    Shiny.addCustomMessageHandler("phs-navigate", function (msg) {
      if (!msg || !msg.path) return;
      setHashForPage(msg.path);
      navigateToHash();
    });

    Shiny.addCustomMessageHandler("phs-navigate-back", function (_msg) {
      history.back();
    });
  }

  // Initialise once Shiny is connected
  $(document).on("shiny:connected", function () {
    defaultTab = getActiveTab();
    observeNavChanges();
    observeNavClicks();
    updateNavHrefs();

    // Set initial skip link and header state for the active page
    updateSkipLink(defaultTab);
    updateHeaderForPage(defaultTab);

    // Normalise the URL immediately on connect.
    // shiny:inputchanged is unreliable for the initial tab binding (it may not
    // fire a "changed" event for the default value). Calling setHashForPage
    // here ensures /# appears on every page load, even when no hash was present
    // in the original URL. setHashForPage uses replaceState when there is no
    // existing hash, so no ghost history entry is created.
    if (!window.location.hash) {
      setHashForPage(defaultTab || HOME_TAB_ID);
    }

    // If the URL contains a non-home page hash, navigate to that page.
    // Suppress focus movement for this initial hash restore — it is a URL
    // state restoration, not a user navigation. phs-navbar.js reads and
    // resets window.__phsSuppressFocusMove inside moveFocusToActivePage().
    if (parseHash().pageId) {
      window.__phsSuppressFocusMove = true;
      setTimeout(function () {
        navigateToHash();
      }, 100);
    }
  });
})();
