/**
 * PHS Router - URL Hash Navigation
 *
 * URL format:
 *   /#                            → home (root of the app)
 *   #/page-id                     → any other page
 *   #/page-id?key=val             → page with query params
 *   #/page-id#section-id          → page with in-page section anchor
 *   #/page-id?key=val#section-id  → page with query AND section anchor
 *
 * The fragment identifier carries the page id; an OPTIONAL second `#`
 * within the fragment carries an in-page section anchor used by the
 * page-level TOC sidebar.
 *
 * - Page navigation updates the hash to #/page-id (no section) - the
 *   section is page-scoped and is dropped when the user changes page.
 * - TOC link clicks update the hash via pushState to
 *   #/page-id#section-id without re-routing.
 * - Initial page load activates the page named in the hash before Shiny
 *   starts, then scrolls to the section (if any) once connected.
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

  try {
    var NAV_ID = "phs-nav";
    var NAV_GOTO_INPUT = "phs-nav-goto";
    var ROUTE_PARAMS_INPUT = "phs-route-params";

    // The fallback target for a bare hash ("#", reached directly or via
    // back/forward). Set once at shiny:connected to the first page link in
    // navigation order, mirroring the server's resolve_entry_page() default,
    // rather than to whichever page happens to be active at that moment.
    var defaultTab = null;

    // Flag to suppress hash updates during programmatic navigation
    var suppressHashUpdate = false;

    // The home tab uses /# (bare hash, no path segment).
    // Matches PAGE_ID_HOME = "home" in R/route_constants.R.
    // Using a constant avoids relying on defaultTab, which is captured at
    // shiny:connected and may be null if bslib's tabset binding has not yet
    // run its first DOM mutation.
    var HOME_TAB_ID = "home";

    // Route registry: maps the id-safe page id (used by the DOM, Shiny and
    // bslib) to the pretty URL route, and the inverse. Populated on connect
    // from the inline <script id="phs-route-registry"> the server emits. The
    // router translates URL <-> page id by lookup, never by string surgery, so
    // a page id can stay strictly id-safe while its URL keeps a "/" hierarchy.
    var idToRoute = {};
    var routeToId = {};

    function loadRouteRegistry() {
      var el = document.getElementById("phs-route-registry");
      if (!el) return;
      var map;
      try {
        map = JSON.parse(el.textContent || "{}");
      } catch (_e) {
        return;
      }
      idToRoute = map || {};
      routeToId = {};
      for (var id in idToRoute) {
        if (Object.prototype.hasOwnProperty.call(idToRoute, id)) {
          routeToId[idToRoute[id]] = id;
        }
      }
    }

    // =========================================================================
    // Hash parsing
    // =========================================================================

    /**
     * Parse the hash fragment.
     * Hash format:
     *   #                            → home (pageId = "")
     *   #/page-id                    → inner page
     *   #/page-id?k=v                → inner page with query params
     *   #/page-id#section            → inner page with TOC section anchor
     *   #/page-id?k=v#section        → all three
     *
     * Returns { pageId, query, section } where the latter two are
     * defaulted (`{}` and `""`) when not present.
     */
    function parseHash() {
      var h = window.location.hash;
      if (!h || h === "#") return { pageId: "", query: {}, section: "" };

      // Only handle our #/ format
      if (h.charAt(1) !== "/") return { pageId: "", query: {}, section: "" };

      // Strip "#/" prefix
      var withoutPrefix = h.substring(2);
      var sectionIdx = withoutPrefix.indexOf("#");
      var beforeSection, sectionPart;
      if (sectionIdx >= 0) {
        beforeSection = withoutPrefix.substring(0, sectionIdx);
        sectionPart = withoutPrefix.substring(sectionIdx + 1);
      } else {
        beforeSection = withoutPrefix;
        sectionPart = "";
      }

      var qIndex = beforeSection.indexOf("?");
      var pathPart =
        qIndex >= 0 ? beforeSection.substring(0, qIndex) : beforeSection;
      var queryPart = qIndex >= 0 ? beforeSection.substring(qIndex + 1) : "";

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

      // Resolve the URL route back to the id-safe page id via the registry,
      // falling back to the raw value (robust to stale URLs / hand-built links).
      var rawPath = pathPart ? decodeURIComponent(pathPart) : "";
      var pageId =
        rawPath && Object.prototype.hasOwnProperty.call(routeToId, rawPath)
          ? routeToId[rawPath]
          : rawPath;

      return {
        pageId: pageId,
        query: query,
        section: sectionPart ? decodeURIComponent(sectionPart) : "",
      };
    }

    /**
     * Build a hash string for a (pageId, section?) pair. The home tab
     * uses a bare "#"; other pages use "#/<pageId>"; the optional
     * section is appended as "#<section>".
     */
    function buildHash(pageId, section) {
      var base;
      if (pageId === HOME_TAB_ID) {
        base = "#";
      } else {
        // Map the id-safe page id to its pretty route for display. Each route
        // segment is encoded; the "/" separators stay literal.
        var route = Object.prototype.hasOwnProperty.call(idToRoute, pageId)
          ? idToRoute[pageId]
          : pageId;
        base = "#/" + route.split("/").map(encodeURIComponent).join("/");
      }
      if (section && section.length > 0) {
        return base + "#" + encodeURIComponent(section);
      }
      return base;
    }

    // =========================================================================
    // URL updates
    // =========================================================================

    /**
     * Update the URL hash for page navigation. Always uses pushState so
     * the Back button steps through the app's own pages.
     *
     * This can't branch on `!window.location.hash` to decide between
     * replaceState/pushState: a URL ending in a bare "#" (what the home
     * page's hash normalises to) reads back as `location.hash === ""`
     * per the URL spec, identical to "no hash at all". Branching on that
     * emptiness causes the first real navigation away from home to
     * be silently replaceState'd instead of pushState'd, so a Back button
     * does nothing after a single click. See normalizeInitialUrl() for
     * the one legitimate replaceState case.
     */
    function setHashForPage(pageId) {
      if (!pageId || suppressHashUpdate) return;

      // Tab navigation always strips any section: sections are page-scoped
      // and a tab switch invalidates the previous page's TOC anchor.
      var newUrl = window.location.pathname + buildHash(pageId, "");

      if (window.location.pathname + window.location.hash !== newUrl) {
        history.pushState(null, "", newUrl);
      }
    }

    /**
     * One-time correction of a bare URL (no hash at all) to the home hash on
     * initial load. Uses replaceState so this normalisation doesn't become
     * a Back-button step — pushState here would add a ghost entry
     * and force the user to press Back twice to leave the app. Only called
     * once, from the shiny:connected handler, before any real navigation can
     * occur - every actual navigation goes through setHashForPage() above,
     * which always pushes.
     */
    function normalizeInitialUrl(pageId) {
      if (!pageId || window.location.hash) return;
      var newUrl = window.location.pathname + buildHash(pageId, "");
      if (window.location.pathname + window.location.hash !== newUrl) {
        history.replaceState(null, "", newUrl);
      }
    }

    /**
     * Update the URL to reflect a section anchor on the current page,
     * leaving the pageId untouched. Used by the TOC click handler.
     * Uses pushState so the back-button moves between TOC positions.
     */
    function setSectionForCurrentPage(section) {
      if (suppressHashUpdate) return;
      var parsed = parseHash();
      var pageId = parsed.pageId || getActiveTab() || HOME_TAB_ID;
      var newUrl = window.location.pathname + buildHash(pageId, section || "");
      if (window.location.pathname + window.location.hash !== newUrl) {
        history.pushState(null, "", newUrl);
      }
    }
    // Expose so phs-toc.js (separate htmlDependency) can call into the
    // router without re-implementing buildHash / pageId resolution.
    window.__phsRouter = window.__phsRouter || {};
    window.__phsRouter.setSectionForCurrentPage = setSectionForCurrentPage;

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
     * When the hash carries a section anchor, scroll to it after a short
     * delay (allowing the target page's nav_panel to render).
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

      Shiny.setInputValue(
        ROUTE_PARAMS_INPUT,
        {
          params: {},
          query: parsed.query,
        },
        { priority: "event" },
      );

      if (parsed.section) {
        // Defer the scroll so the target page's <section id="..."> has
        // entered the DOM after the tab switch. 300ms balances "feels
        // instant" against "page has rendered" — a skeleton-frame pattern
        // is the planned replacement once charts/tables support it.
        window.setTimeout(function () {
          scrollToSection(parsed.section);
        }, 300);
      }
    }

    /**
     * Activate the page named in the URL before Shiny binds its outputs.
     *
     * Shiny decides which outputs to compute in its first round trip from
     * what is visible in the page at the moment it binds them, and it
     * binds one tick after the document is ready. Switching the tab here,
     * at document-ready, runs before that tick, so a session opened on a
     * bookmarked page computes that page's outputs first and never
     * computes the home page's. The server confirms the choice from the
     * same hash and corrects the tab only if this switch did not happen.
     *
     * The active class goes on the link and on the matching pane, and on
     * nothing else. bslib's compatibility layer reads a list item
     * carrying it as Bootstrap 3 markup and then switches every tab for
     * the rest of the session through a plugin that resolves the pane
     * from the link's href, which this router rewrites to a route, so a
     * list item must never carry it. Removing the class from everything
     * under the nav covers the list item the server marked as well.
     */
    function activateEntryTab() {
      loadRouteRegistry();
      var pageId = parseHash().pageId;
      // The hash is user-controlled. Only an id-safe value may be built
      // into a selector, and every page id the package generates is one.
      if (!pageId || !/^[A-Za-z0-9_-]+$/.test(pageId)) return;
      var nav = document.getElementById(NAV_ID);
      if (!nav) return;
      // :not(.dropdown-toggle) is part of the same selector rather than a
      // separate check on the result, so a topic dropdown whose title
      // slugs to the same id as a page cannot match the toggle instead.
      var link = nav.querySelector(
        'a[data-value="' + pageId + '"]:not(.dropdown-toggle)',
      );
      if (!link) return;
      // A card can carry a tabset of its own (a chart's Chart / Data
      // tabs, for one), and those panes look exactly like a page's. Both
      // lookups go through the tabset id the navbar and its own
      // .tab-content share, so only the navbar's pages are touched and a
      // card's tabs keep whichever pane they had open. The id is
      // server-generated, so it needs no alphabet check.
      var tabsetId = nav.getAttribute("data-tabsetid");
      if (!tabsetId) return;
      var content = document.querySelector(
        '.tab-content[data-tabsetid="' + tabsetId + '"]',
      );
      if (!content) return;
      var pane = content.querySelector(
        ':scope > .tab-pane[data-value="' + pageId + '"]',
      );
      if (!pane) return;
      if (pane.classList.contains("active")) return;

      nav.querySelectorAll(".active").forEach(function (el) {
        el.classList.remove("active");
      });
      content
        .querySelectorAll(":scope > .tab-pane.active")
        .forEach(function (el) {
          el.classList.remove("active", "show");
        });

      link.classList.add("active");
      pane.classList.add("active");
    }

    // Document-ready runs before Shiny's deferred start, which is the
    // whole point. The script is loaded in the head, so the nav does not
    // exist yet when this file first runs.
    if (document.readyState === "loading") {
      document.addEventListener("DOMContentLoaded", activateEntryTab);
    } else {
      activateEntryTab();
    }

    /**
     * Smooth-scroll to a section element by its DOM id. No-op when the
     * element doesn't exist (e.g. stale URL from a deleted section).
     */
    function scrollToSection(sectionId) {
      if (!sectionId) return;
      var el = document.getElementById(sectionId);
      if (el) {
        el.scrollIntoView({ behavior: "smooth", block: "start" });
      }
    }
    // Exposed for phs-toc.js (its click handler does the scroll itself
    // for instant feedback - no Shiny round-trip - and shares this
    // helper so the scroll behaviour stays consistent across handlers).
    window.__phsRouter = window.__phsRouter || {};
    window.__phsRouter.scrollToSection = scrollToSection;
    // Expose parseHash so phs-toc.js can read the current URL section
    // without re-implementing the parsing rules. Single source of truth
    // for "what does this hash mean".
    window.__phsRouter.parseHash = parseHash;

    // =========================================================================
    // Event listeners
    // =========================================================================

    /**
     * Update the skip-to-main link href to target the active page's main element.
     * Each page's <main> has a unique ID: main-content-{page_id}
     */
    function updateSkipLink(pageId) {
      var skipLink = document.querySelector(".skip-to-main");
      if (skipLink && pageId) {
        skipLink.setAttribute("href", "#main-content-" + pageId);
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
        // Set the human-readable route URL on href. Sections are
        // page-scoped so navbar links never carry one - use buildHash
        // with no section.
        link.setAttribute("href", buildHash(pageId, ""));
      }
    }

    function observeNavChanges() {
      $(document).on("shiny:inputchanged", function (event) {
        if (event.name === NAV_ID) {
          setHashForPage(event.value);
          updateSkipLink(event.value);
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

    /**
     * Internal links (phs_internal_link) carry their target page id in
     * data-phs-link-to. One delegated listener serves every link, including
     * links rendered later by the server, and nothing is written inline.
     */
    function observeInternalLinks() {
      document.addEventListener("click", function (e) {
        var link = e.target.closest("a[data-phs-link-to]");
        if (!link) return;
        e.preventDefault();
        var target = link.getAttribute("data-phs-link-to");
        if (!target || !window.Shiny) return;
        Shiny.setInputValue(NAV_GOTO_INPUT, target, { priority: "event" });
      });
    }

    /**
     * Give each internal link its route hash as href so it reads as a real
     * address (copy link, open in new tab) even before any click handling.
     */
    function updateInternalLinkHrefs() {
      var links = document.querySelectorAll("a[data-phs-link-to]");
      for (var i = 0; i < links.length; i++) {
        var target = links[i].getAttribute("data-phs-link-to");
        if (target) links[i].setAttribute("href", buildHash(target, ""));
      }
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
      loadRouteRegistry();
      // The first page link in navigation order, not whichever page
      // activateEntryTab() made active — a bare hash reached later (Home,
      // then another page, then Back) must land on the first page, not on
      // the page that happened to be showing when this handler ran.
      var firstLink = document.querySelector(
        "#" + NAV_ID + " a[data-value]:not(.dropdown-toggle)",
      );
      defaultTab = firstLink ? firstLink.getAttribute("data-value") : null;
      observeNavChanges();
      observeNavClicks();
      updateNavHrefs();
      observeInternalLinks();
      updateInternalLinkHrefs();

      // Set initial skip link for the page actually shown, which is the
      // active tab activateEntryTab() switched to, not the navigation-order
      // fallback defaultTab now holds.
      updateSkipLink(getActiveTab() || defaultTab);

      // Normalise the URL immediately on connect.
      // shiny:inputchanged is unreliable for the initial tab binding (it may not
      // fire a "changed" event for the default value). Calling
      // normalizeInitialUrl() here ensures /# appears on every page load, even
      // when no hash was present in the original URL. It replaceState's (no
      // ghost history entry) and is a no-op if a hash is already present.
      normalizeInitialUrl(defaultTab || HOME_TAB_ID);

      // The entry page is already active (activateEntryTab ran at
      // document-ready) and the server confirmed it from the same hash, so
      // nothing navigates here. What remains is page-scoped detail the
      // server and the page need once connected: query parameters and a
      // section anchor. This send happens on every connect, empty when the
      // URL carries no query string — the observer on the server ignores an
      // initial NULL, so an empty payload here is harmless.
      var parsed = parseHash();
      Shiny.setInputValue(
        ROUTE_PARAMS_INPUT,
        { params: {}, query: parsed.query },
        { priority: "event" },
      );
      if (parsed.section) {
        // Defer the scroll so the target page's <section id="..."> has
        // entered the DOM. 300ms balances "feels instant" against "page
        // has rendered".
        window.setTimeout(function () {
          scrollToSection(parsed.section);
        }, 300);
      }
    });
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-router] init failed:", _phs_err);
    }
  }
})();
