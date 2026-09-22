/**
 * PHS Navbar Enhancement
 *
 * Provides mobile navbar UX improvements:
 * - Adds backdrop overlay when navbar is open
 * - Click outside to close
 * - Click nav link to close
 * - Escape key to close
 *
 * Corrects the ARIA semantics of bslib's page_navbar() output
 */
(function () {
  try {
    ("use strict");

    function updateNavbarOnScroll() {
      const nav = document.querySelector(".navbar");
      if (!nav) return;
      const body = document.body;
      const banner = document.querySelector(".phs-banner");
      const tab_content = document.querySelector(".tab-content");

      // banner and tab_content are optional, skip classList toggles
      // on absent parts rather than.
      const toggleShrunk = (state) => {
        const els = [nav, body, banner, tab_content];
        for (const el of els) {
          if (el && el.classList) el.classList.toggle("shrunk", state);
        }
      };

      const observer = new IntersectionObserver(
        ([entry]) => {
          toggleShrunk(!entry.isIntersecting);
        },
        { threshold: [1.0] },
      );

      const sentinel = document.createElement("div");
      sentinel.style.position = "absolute";
      sentinel.style.top = "0";
      sentinel.style.width = "100%";
      sentinel.style.height = "1px";

      document.body.appendChild(sentinel);

      observer.observe(sentinel);
    }

    function closeNavbar() {
      var collapse = document.querySelector(".navbar-collapse");
      if (!collapse || !collapse.classList.contains("show")) return;

      // Check if Bootstrap is loaded
      if (typeof bootstrap !== "undefined" && bootstrap.Collapse) {
        var bsCollapse = bootstrap.Collapse.getInstance(collapse);
        if (bsCollapse) bsCollapse.hide();
      }
    }

    function isMobileView() {
      return window.innerWidth < 992; // Bootstrap's lg breakpoint
    }

    /**
     * Prevent dropdowns from auto-opening when bslib programmatically adds .show
     * to a dropdown-menu during tab activation (e.g. when the router navigates to
     * a page inside a nav_menu, or on page load with a hash pointing to such a page).
     *
     * Strategy: track which toggle the user explicitly clicked. Only that toggle's
     * dropdown is permitted to open. The flag is cleared in a setTimeout macrotask
     * inside the MutationObserver's allowed branch — macrotasks run after all pending
     * microtasks (including MutationObserver), so the flag is never cleared before
     * the observer validates the mutation. Any further .show additions after that
     * point are programmatic (bslib re-adding for an "active child" indicator) and
     * are blocked.
     *
     * Programmatic closes use direct classList manipulation only. Calling
     * Bootstrap.Dropdown.hide() fires hide.bs.dropdown / hidden.bs.dropdown, which
     * can interleave with an in-progress tab switch and cause routing instability.
     */
    function preventAutoOpenDropdowns(navbar) {
      var userClickedToggle = null;

      // Record which toggle element the user just activated (mouse, keyboard, touch).
      function markUserInteraction(toggle) {
        if (toggle && toggle.closest(".navbar")) {
          userClickedToggle = toggle;
        }
      }

      document.addEventListener(
        "mousedown",
        function (e) {
          var toggle = e.target.closest(".dropdown-toggle");
          if (toggle) markUserInteraction(toggle);
        },
        true,
      );

      document.addEventListener(
        "keydown",
        function (e) {
          if (e.key === "Enter" || e.key === " ") {
            var toggle = e.target.closest(".dropdown-toggle");
            if (toggle) markUserInteraction(toggle);
          }
        },
        true,
      );

      document.addEventListener(
        "touchstart",
        function (e) {
          var toggle = e.target.closest(".dropdown-toggle");
          if (toggle) markUserInteraction(toggle);
        },
        true,
      );

      // Watch for .show class being added to dropdown menus using MutationObserver.
      var observer = new MutationObserver(function (mutations) {
        mutations.forEach(function (mutation) {
          if (
            mutation.type === "attributes" &&
            mutation.attributeName === "class"
          ) {
            var element = mutation.target;

            if (
              !element.classList.contains("dropdown-menu") ||
              !element.classList.contains("show") ||
              !element.closest(".navbar")
            )
              return;

            var dropdown = element.closest(".dropdown");
            var toggle = dropdown
              ? dropdown.querySelector(".dropdown-toggle")
              : null;

            if (toggle !== userClickedToggle) {
              // Programmatic open — remove .show via direct class manipulation.
              // Do NOT call Bootstrap.Dropdown.hide() here: that fires
              // hide.bs.dropdown and hidden.bs.dropdown, which can interfere with
              // an ongoing tab switch (routing instability).
              element.classList.remove("show");
              if (dropdown) dropdown.classList.remove("show");
            } else {
              // User-initiated open — allow. Reset the flag in a setTimeout
              // macrotask so it fires AFTER this MutationObserver callback (a
              // microtask) completes.
              //
              // Why not shown.bs.dropdown? Bootstrap dispatches that event
              // synchronously (dispatchEvent) as part of its open sequence, so
              // it runs BEFORE MutationObserver microtasks. Resetting
              // userClickedToggle there clears the flag before this callback
              // runs — the observer then sees toggle !== null and removes .show,
              // making the dropdown appear completely unresponsive.
              //
              // setTimeout(fn, 0) is a macrotask; macrotasks always run after
              // all pending microtasks, guaranteeing the flag is cleared only
              // after the observer has finished processing this mutation.
              setTimeout(function () {
                userClickedToggle = null;
              }, 0);
            }
          } else if (mutation.type === "childList") {
            // Observe any dropdown menus added to the DOM dynamically.
            mutation.addedNodes.forEach(function (node) {
              if (node.nodeType !== 1) return;
              if (node.classList && node.classList.contains("dropdown-menu")) {
                observer.observe(node, {
                  attributes: true,
                  attributeFilter: ["class"],
                });
              }
              if (node.querySelectorAll) {
                node
                  .querySelectorAll(".dropdown-menu")
                  .forEach(function (menu) {
                    observer.observe(menu, {
                      attributes: true,
                      attributeFilter: ["class"],
                    });
                  });
              }
            });
          }
        });
      });

      navbar.querySelectorAll(".dropdown-menu").forEach(function (menu) {
        observer.observe(menu, {
          attributes: true,
          attributeFilter: ["class"],
        });
      });

      observer.observe(navbar, { childList: true, subtree: true });
    }

    function updateCollapsePosition() {
      var navbar = document.querySelector(".navbar");
      var collapse = document.querySelector(".navbar-collapse");

      if (!navbar || !collapse) return;

      // Get navbar height (always from top of viewport, not current scroll position)
      var navbarRect = navbar.getBoundingClientRect();
      var navbarHeight = navbarRect.height;
      var navbarTop = navbarRect.top + window.pageYOffset; // Account for scroll

      // For fixed positioning, use the height directly (not scroll-adjusted position)
      collapse.style.top = navbarHeight + "px";

      // Calculate max height for collapse (viewport - navbar - small buffer)
      var maxHeight = window.innerHeight - navbarHeight - 20; // 20px buffer
      collapse.style.maxHeight = maxHeight + "px";

      // Set CSS custom property for backdrop positioning
      navbar.style.setProperty("--phs-navbar-height", navbarHeight + "px");
    }

    /**
     * Resolve the active page's <main> element.
     *
     * Each materialised phs_page renders a <main id="main-content-${pageId}">
     * We read the active nav link's data-value to get the page id, then look up
     * the main element by id.
     *
     * `:not(.dropdown-toggle)` filters out:
     *   - The topic-dropdown toggle
     *   - The "More" / About dropdown toggle
     * which also gain `.active` (set by syncDropdownToggleActive) when one of its
     * children is the current page — but the toggle's data-value is the topic id,
     * not a page id, and there is no <main> for it.
     *
     */
    function getActivePageMain() {
      var activeLink = document.querySelector(
        "#phs-nav a.active[data-value]:not(.dropdown-toggle)",
      );
      if (!activeLink) return null;
      var pageId = activeLink.getAttribute("data-value");
      return document.getElementById("main-content-" + pageId);
    }

    /**
     * Move keyboard focus to the active page's H1 and scroll the page so the
     * full page header (eyebrow + H1 + lede + meta) is visible below the fixed
     * navbar and sticky banner.
     *
     * Scroll target is <main> (not the H1) so that any introductory content
     * inside <header> — the eyebrow above the H1 in particular — is also
     * inside the visible region after the jump. The vertical offset for the
     * navbar + banner comes from `scroll-padding-top` on <html>, set via
     * --phs-navbar-height + --phs-banner-height in CSS, so this function
     * never needs to compute pixel offsets.
     */
    function focusActivePageHeading() {
      requestAnimationFrame(function () {
        var mainEl = getActivePageMain();
        if (!mainEl) return;
        var heading = mainEl.querySelector('h1, [role="heading"]');
        if (!heading) return;
        heading.setAttribute("tabindex", "-1");
        // preventScroll: true so the browser does not auto-scroll the H1 to the
        // viewport top (where it would sit behind the navbar/banner). We then
        // explicitly scroll the <main> top into view, which respects
        // scroll-padding-top.
        heading.focus({ preventScroll: true });
        mainEl.scrollIntoView({ block: "start", behavior: "smooth" });
      });
    }

    /**
     * Reset scroll to the top of the page on navigation.
     *
     * Smooth-scrolls when reduced-motion is not preferred; jumps instantly
     * otherwise (WCAG 2.3.3 / prefers-reduced-motion).
     */
    function resetScrollOnNavigation() {
      var prefersReduced =
        window.matchMedia &&
        window.matchMedia("(prefers-reduced-motion: reduce)").matches;
      window.scrollTo({ top: 0, behavior: prefersReduced ? "auto" : "smooth" });
    }

    /**
     * Wire the skip-to-main link to JS-managed focus movement.
     */
    function wireSkipLink() {
      document.addEventListener("click", function (event) {
        var skipLink = event.target.closest(".skip-to-main");
        if (!skipLink) return;
        event.preventDefault();
        focusActivePageHeading();
      });
    }

    /**
     * Banner dismiss. The dismiss button and .phs-banner-message are
     * siblings inside .phs-banner-content, so the button's closest
     * .phs-banner is the whole strip, two levels further up, and hiding
     * that strip is what actually removes the banner from view.
     */
    function wireBannerDismiss() {
      document.addEventListener("click", function (event) {
        var btn = event.target.closest(".phs-banner-dismiss");
        if (!btn) return;
        var strip = btn.closest(".phs-banner");
        if (strip) strip.classList.add("phs-hidden");
        syncBannerHeight();
      });
    }

    /**
     * Track the banner height as a CSS custom property.
     */
    function syncBannerHeight() {
      var banner = document.querySelector(".phs-banner");
      var height = banner ? banner.getBoundingClientRect().height : 0;
      document.documentElement.style.setProperty(
        "--phs-banner-height",
        height + "px",
      );
    }

    /**
     * Strip bslib's tablist ARIA attributes from the navbar.
     *
     * Runs at init and again after every tab switch (shown.bs.tab) so any
     * re-application by bslib or Bootstrap's Tab plugin is reverted. The
     * MutationObserver in initAccessibleNavbar covers events between switches.
     */
    function cleanupAriaAttributes(navUl) {
      // Remove tablist role from the <ul>
      navUl.removeAttribute("role");

      // Remove role="presentation" from top-level <li> items
      navUl.querySelectorAll(":scope > li").forEach(function (li) {
        li.removeAttribute("role");
      });

      // Fix top-level nav links: remove tab semantics, ensure Tab-key reachable
      navUl
        .querySelectorAll(":scope > li > a.nav-link")
        .forEach(function (link) {
          link.removeAttribute("role");
          link.removeAttribute("aria-selected");
          link.setAttribute("tabindex", "0");
          if (link.classList.contains("dropdown-toggle")) {
            link.setAttribute("aria-haspopup", "true");
          }
        });

      navUl.querySelectorAll(".dropdown-menu").forEach(function (item) {
        item.setAttribute("role", "menu");
        item.querySelectorAll(".dropdown-item").forEach(function (link) {
          link.setAttribute("role", "menuitem");
        });
      });

      // Fix dropdown items that bslib marks with role="tab"
      navUl
        .querySelectorAll('.dropdown-menu .dropdown-item[role="tab"]')
        .forEach(function (item) {
          item.removeAttribute("role");
          item.removeAttribute("aria-selected");
        });
    }

    /**
     * Replace bslib's tablist ARIA pattern with proper navigation semantics.
     *
     * bslib's page_navbar() emits Bootstrap tab markup (role="tablist" /
     * role="tab" / role="tabpanel"), which is wrong for a primary nav bar
     * — that should be a navigation landmark with link semantics.
     *
     * Bootstrap's tab.js manages tabindex only on [role="tab"] elements,
     * stripping the role also stops Bootstrap from re-applying
     * tabindex="-1" on inactive links, so the one-time tabindex="0"
     * assignment below is permanent. data-bs-toggle="tab" and the
     * .shiny-tab-input class are left in place so visual pane switching
     * and Shiny's input tracking still work.
     */
    function initAccessibleNavbar() {
      var NAV_ID = "phs-nav";
      var navUl = document.getElementById(NAV_ID);
      if (!navUl) return;

      // ── Repeatable cleanup (also called after every tab switch) ──────────
      cleanupAriaAttributes(navUl);

      // ── One-time setup (only needed at init, not after tab switches) ─────

      // Mark the currently active link with aria-current="page".
      // This replaces aria-selected as the correct indicator for navigation.
      var activeLink = navUl.querySelector("a.active[data-value]");
      if (activeLink) {
        activeLink.setAttribute("aria-current", "page");
      }

      // A session opened on a page inside a dropdown has that link active
      // from the start, and the toggle above it needs to say so too.
      syncDropdownToggleActive(activeLink);

      // Remove tabpanel roles from content panes.
      // Each pane wraps a <main role="main"> element which already provides
      // the content landmark. The outer .tab-pane div doesn't need an ARIA role.
      document.querySelectorAll(".tab-pane").forEach(function (pane) {
        pane.removeAttribute("role");
        pane.removeAttribute("aria-labelledby");
      });

      // Add aria-label to each dropdown menu so screen readers identify which
      // submenu has been entered. Without it, NVDA/JAWS announce only
      // "level 2, list X items" with no indication of which dropdown.
      navUl.querySelectorAll(".dropdown").forEach(function (dropdown) {
        var toggle = dropdown.querySelector(".dropdown-toggle");
        var menu = dropdown.querySelector(".dropdown-menu");
        if (toggle && menu && !menu.getAttribute("aria-label")) {
          menu.setAttribute("aria-label", toggle.textContent.trim());
        }
      });

      // Mark the <li> that bslib's nav_item() wraps around .phs-theme-mode-selector
      // as role="none" (presentational). bslib adds the <li class="nav-item"> wrapper,
      // which some screen readers count as a separate list item — giving 11 instead of
      // 10 in the More menu. role="none" makes the <li> transparent to ARIA counting;
      // the toggle button itself is the meaningful interactive item.
      navUl
        .querySelectorAll(".dropdown-menu .phs-theme-mode-selector")
        .forEach(function (sel) {
          var li = sel.parentElement;
          if (li && li.tagName === "LI") {
            li.setAttribute("role", "none");
          }
        });

      // Hide decorative <hr> dividers in dropdown menus from the accessibility tree.
      // bslib renders nav_item(tags$hr()) as <li class="bslib-nav-item"><hr></li>
      // with no ARIA attributes. Screen readers count them as list items, inflating
      // the announced count in the More menu (expected 8, announced as 9–10 because
      // two <hr> dividers are counted: theme + HR + 2 about + HR + 5 compliance = 10).
      navUl.querySelectorAll(".dropdown-menu > li").forEach(function (li) {
        if (li.children.length === 1 && li.children[0].tagName === "HR") {
          li.setAttribute("aria-hidden", "true");
        }
      });

      // ── Reactive guard: MutationObserver ─────────────────────────────────
      // Permanently guard against post-init re-application of tablist attributes.
      //
      // Shiny's bslib binding or Bootstrap's Tab plugin may re-apply role="tab" and
      // tabindex="-1" on inactive links after shiny:sessioninitialized (e.g. during
      // the first server round-trip). Rather than tracing every code path that might
      // cause this, a MutationObserver on each link immediately corrects any reversion.
      var attrObserver = new MutationObserver(function (mutations) {
        mutations.forEach(function (mutation) {
          var el = mutation.target;
          // Top-level nav links: restore tabindex to 0 if Bootstrap reverts it
          if (
            mutation.attributeName === "tabindex" &&
            el.getAttribute("tabindex") === "-1"
          ) {
            el.setAttribute("tabindex", "0");
          }
          // All observed elements: strip role="tab" if re-applied
          if (
            mutation.attributeName === "role" &&
            el.getAttribute("role") === "tab"
          ) {
            el.removeAttribute("role");
          }
          // Top-level nav <li>: strip role="presentation" if bslib re-applies it.
          // The tablist-pattern role is invalid without a role="tablist" parent;
          // its presence causes AT to flatten child dropdown menus into the outer
          // nav list, inflating the announced item count when a dropdown opens.
          if (
            mutation.attributeName === "role" &&
            el.tagName === "LI" &&
            el.parentElement === navUl &&
            el.getAttribute("role") === "presentation"
          ) {
            el.removeAttribute("role");
          }
          // Dropdown items: strip aria-selected if re-applied (only valid on
          // role="tab" or role="option", both of which we have removed)
          if (
            mutation.attributeName === "aria-selected" &&
            el.matches(".dropdown-item")
          ) {
            el.removeAttribute("aria-selected");
          }
        });
      });
      navUl
        .querySelectorAll(":scope > li > a.nav-link")
        .forEach(function (link) {
          attrObserver.observe(link, {
            attributes: true,
            attributeFilter: ["tabindex", "role"],
          });
        });
      // Also guard the nav ul itself against role="tablist" being re-added
      attrObserver.observe(navUl, {
        attributes: true,
        attributeFilter: ["role"],
      });

      // Guard top-level <li> items against role="presentation" being re-applied
      navUl.querySelectorAll(":scope > li").forEach(function (li) {
        attrObserver.observe(li, {
          attributes: true,
          attributeFilter: ["role"],
        });
      });

      // Guard dropdown items against bslib re-applying role="tab" after navigation.
      navUl
        .querySelectorAll(".dropdown-menu .dropdown-item")
        .forEach(function (item) {
          attrObserver.observe(item, {
            attributes: true,
            attributeFilter: ["role", "aria-selected"],
          });
        });

      // ── Navigation event listeners ───────────────────────────────────────

      /**
       * Sync the .active class on dropdown toggles after every tab navigation.
       *
       * Shiny's tabset binding handles user-click tab switches by manipulating CSS
       * classes directly, bypassing Bootstrap's Tab plugin. This means Bootstrap
       * never adds .active to the parent dropdown toggle when a child page becomes
       * active. This helper both adds and removes .active as appropriate:
       *
       * - If the newly active link is inside a dropdown, that dropdown's toggle
       *   gains .active (the .nav-link.active SCSS rule provides the visual
       *   highlight — .dropdown-toggle also has class nav-link, so the rule
       *   matches without any CSS change).
       * - All other dropdown toggles have .active removed.
       *
       * Called after every tab switch (user-click via the navUl click listener
       * and server-initiated via the shown.bs.tab listener), and once at start
       * from initAccessibleNavbar() for a session that opens on a page inside
       * a dropdown.
       */
      function syncDropdownToggleActive(activeLink) {
        var isInsideDropdown = !!(
          activeLink && activeLink.closest(".dropdown-menu")
        );
        navUl.querySelectorAll(".dropdown").forEach(function (dropdown) {
          var toggle = dropdown.querySelector(".dropdown-toggle");
          if (!toggle) return;
          if (isInsideDropdown && dropdown.contains(activeLink)) {
            // Active page is a child of this dropdown — highlight the toggle.
            toggle.classList.add("active");
            dropdown.classList.add("active");
          } else {
            toggle.classList.remove("active");
            dropdown.classList.remove("active");
          }
        });
      }

      // Keep aria-current in sync with the active tab on every navigation.
      //
      // shiny:inputchanged for NAV_ID fires reliably for all tab changes —
      // user clicks, bslib::nav_select(), and the initial URL hash restore.
      // Relying solely on shown.bs.tab + click listeners is fragile for the
      // hash-restore path because shown.bs.tab may or may not fire depending
      // on bslib's client-side implementation of the nav-select message handler.
      $(document).on("shiny:inputchanged", function (e) {
        if (e.name !== NAV_ID) return;
        var newPageId = e.value;

        // Remove aria-current from all nav links
        navUl.querySelectorAll("a[aria-current]").forEach(function (l) {
          l.removeAttribute("aria-current");
        });

        // Set aria-current on the newly-active link (skip dropdown toggles —
        // those are menus, not the actual destination page)
        var link = navUl.querySelector('a[data-value="' + newPageId + '"]');
        if (link && !link.matches(".dropdown-toggle")) {
          link.setAttribute("aria-current", "page");
        }

        // Sync dropdown toggle .active states
        syncDropdownToggleActive(link);
      });

      // Update aria-current on user-initiated navigation (direct click).
      //
      // Shiny's tabset binding intercepts [data-bs-toggle="tab"] clicks and handles
      // the tab switch itself (directly manipulating CSS classes). This prevents
      // Bootstrap's show/hide sequence from completing, so shown.bs.tab never fires
      // for user clicks. A click listener gives reliable, immediate aria-current
      // tracking for all user-initiated navigation.
      navUl.addEventListener("click", function (e) {
        var link = e.target.closest("a[data-value]");
        // Skip dropdown toggles — clicking them opens the menu, not a page
        if (!link || link.matches(".dropdown-toggle")) return;
        setTimeout(function () {
          navUl.querySelectorAll("a[aria-current]").forEach(function (l) {
            l.removeAttribute("aria-current");
          });
          link.setAttribute("aria-current", "page");
          syncDropdownToggleActive(link);
        }, 0);
        // Plain navigation: scroll to top - only skip-to-main moves keyboard focus
        resetScrollOnNavigation();
      });

      // Also handle server-initiated navigation (bslib nav_select()) which calls
      // Bootstrap's Tab API directly and DOES fire shown.bs.tab.
      // setTimeout defers cleanup until after Shiny's binding has also processed
      // the event (Shiny's listener fires synchronously before ours).
      navUl.addEventListener("shown.bs.tab", function (e) {
        var newLink = e.target;
        setTimeout(function () {
          // Re-run shared cleanup in case Shiny's binding re-applied role/tabindex
          cleanupAriaAttributes(navUl);
          navUl.querySelectorAll("a[aria-current]").forEach(function (l) {
            l.removeAttribute("aria-current");
          });
          if (newLink) newLink.setAttribute("aria-current", "page");
          syncDropdownToggleActive(newLink);
          // Server-initiated navigation (back/forward, bslib nav_select())
          // also resets scroll.
          resetScrollOnNavigation();
        }, 0);
      });
    }

    function init() {
      var navbar = document.querySelector(".navbar");
      var collapse = document.querySelector(".navbar-collapse");

      if (!navbar || !collapse) return;

      // Defer until Bootstrap's global is available — bsicons / Shiny init
      // order isn't guaranteed, so a short retry is more reliable than a
      // DOMContentLoaded race.
      if (typeof bootstrap === "undefined") {
        setTimeout(init, 50);
        return;
      }

      // Prevent dropdowns from auto-opening on navigation (only open on user click)
      preventAutoOpenDropdowns(navbar);

      // Handle navbar shrink on scroll
      updateNavbarOnScroll();

      // Measure the banner once at init and again on resize
      syncBannerHeight();

      // Update collapse position when opening
      collapse.addEventListener("show.bs.collapse", function () {
        updateCollapsePosition();
      });

      // Add/remove backdrop class when navbar opens/closes
      collapse.addEventListener("shown.bs.collapse", function () {
        navbar.classList.add("has-open-collapse");
        updateCollapsePosition(); // Update again after animation
      });

      collapse.addEventListener("hidden.bs.collapse", function () {
        navbar.classList.remove("has-open-collapse");
      });

      // Update position and banner height on window resize
      window.addEventListener("resize", function () {
        if (collapse.classList.contains("show")) {
          updateCollapsePosition();
        }
        syncBannerHeight();
      });

      // Close on backdrop click (clicking outside navbar)
      document.addEventListener("click", function (e) {
        if (!collapse.classList.contains("show")) return;

        // Check if click is outside collapse and not on the toggler button
        if (
          !collapse.contains(e.target) &&
          !e.target.closest(".navbar-toggler")
        ) {
          closeNavbar();
        }
      });

      // Close on nav link click (but NOT dropdown toggles or theme selector buttons).
      // Theme selector buttons are .dropdown-item elements but should not close the
      // navbar — the user needs the navbar open to interact with the theme sub-panel.
      collapse.addEventListener("click", function (e) {
        // Close if clicking:
        // 1. A nav-link that is NOT a dropdown toggle
        // 2. A dropdown-item that is NOT inside the theme mode selector
        if (
          (e.target.matches(".nav-link") &&
            !e.target.matches(".dropdown-toggle") &&
            !e.target.closest(".dropdown-toggle")) ||
          (e.target.matches(".dropdown-item") &&
            !e.target.closest(".phs-theme-mode-selector"))
        ) {
          closeNavbar();
        }
      });

      // Close on Escape key
      document.addEventListener("keydown", function (e) {
        if (e.key === "Escape" && collapse.classList.contains("show")) {
          closeNavbar();
        }
      });
    }

    // Wire the skip-to-main link and banner dismiss unconditionally at module load
    wireSkipLink();
    wireBannerDismiss();

    // Initialize mobile UX when DOM is ready (backdrop, collapse, scroll shrink)
    if (document.readyState === "loading") {
      document.addEventListener("DOMContentLoaded", init);
    } else {
      init();
    }

    // Fix ARIA semantics after all Shiny/bslib client-side bindings have run.
    //
    // initAccessibleNavbar() must run AFTER bslib's tabset binding initialises
    // (which happens during shiny:sessioninitialized, not DOMContentLoaded). The
    // tabset binding re-applies role="tab", aria-selected, and roving tabindex,
    // so calling during init() would be overwritten. shiny:sessioninitialized
    // guarantees all bindings — including bslib's — are complete.
    //
    // setTimeout(fn, 0) defers the call by one event-loop tick. Shiny's post-init
    // flush cycle (first server round-trip that sends initial input values back to
    // the client) may re-apply tablist attributes synchronously within the same
    // tick as shiny:sessioninitialized. Deferring ensures we run after that flush.
    // The MutationObserver set up inside initAccessibleNavbar() then guards
    // permanently against any subsequent re-application.
    //
    // jQuery ($) is available here because Shiny includes it as a dependency
    // before any user JS files are loaded.
    $(document).on("shiny:sessioninitialized", function () {
      setTimeout(initAccessibleNavbar, 0);
    });
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-navbar] init failed:", _phs_err);
    }
  }
})();
