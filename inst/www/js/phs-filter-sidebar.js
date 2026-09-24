/**
 * PHS Filter Sidebar
 *
 * Behaviour for the page filter sidebar and the navbar Filters control that
 * opens it:
 *   1. Collapse to nothing on wide screens, remembered for the session.
 *   2. Drawer below 992px, with focus kept inside and returned on close.
 *   3. The navbar control shows only for the active page's sidebar, and
 *      carries its open state and active filter count.
 *   4. Group reset buttons send the group key to the server.
 *   5. The footer hides itself when it has nothing to show.
 */
(function () {
  "use strict";

  try {
    var NARROW = window.matchMedia("(max-width: 991.98px)");
    var STORE_KEY = "phs-filter-sidebar-collapsed";
    var FOCUSABLE =
      'a[href], button:not([disabled]), input:not([disabled]):not([type="hidden"]), ' +
      'select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])';

    function readCollapsed() {
      try {
        return window.sessionStorage.getItem(STORE_KEY) === "true";
      } catch (_e) {
        return false;
      }
    }
    function writeCollapsed(value) {
      try {
        window.sessionStorage.setItem(STORE_KEY, value ? "true" : "false");
      } catch (_e) {
        // Storage can be blocked. The sidebar still works for this page.
      }
    }

    function gridOf(sidebar) {
      return sidebar.closest(".phs-page-grid");
    }

    // The one navbar control tracks whichever page is open, because only
    // one .tab-pane is ever active at a time. See phs-router.js.
    function navbarControl() {
      return document.querySelector(".phs-navbar-filters");
    }
    function activeSidebar() {
      return document.querySelector(".tab-pane.active .phs-filter-sidebar");
    }
    function countFor(sidebar) {
      return sidebar.querySelectorAll(".phs-filter-clear-btn:not(.d-none)").length;
    }

    // 1. Collapse --------------------------------------------------------------
    function setCollapsed(sidebar, collapsed, moveFocus) {
      if (NARROW.matches) collapsed = false;
      sidebar.classList.toggle("phs-filter-sidebar--collapsed", collapsed);
      var grid = gridOf(sidebar);
      if (grid) grid.classList.toggle("phs-page-grid--filters-collapsed", collapsed);
      var hide = sidebar.querySelector(".phs-filter-sidebar__hide");
      if (hide) hide.setAttribute("aria-expanded", collapsed ? "false" : "true");
      syncNavbarControl();
      if (moveFocus) {
        var control = navbarControl();
        if (collapsed && control) control.focus();
        if (!collapsed) sidebar.querySelector(".phs-filter-sidebar__title").focus();
      }
    }

    // 2. Drawer ----------------------------------------------------------------
    var openDrawer = null;

    function trapFocus(e) {
      if (!openDrawer) return;
      if (e.key === "Escape") {
        // An open tree-select panel is a second, nested dismissable layer,
        // but only while focus is actually inside it or on its trigger.
        // Checking merely "is some panel open somewhere in the drawer"
        // was wrong: a reader can Tab out of an open panel (nothing
        // closes it on blur), and Escape then found an open panel,
        // returned, and did nothing, because the element that now holds
        // focus has no Escape handler of its own. Scoping the check to
        // the focused element's own ancestor tree-select fixes that: this
        // branch only defers when that ancestor's own panel is the one
        // that is open.
        var focusedSelect =
          document.activeElement && document.activeElement.closest
            ? document.activeElement.closest(".phs-tree-select")
            : null;
        var focusedPanelOpen =
          focusedSelect &&
          focusedSelect.querySelector(".phs-tree-select-panel:not([hidden])");
        if (focusedPanelOpen) {
          // Returning here without stopping propagation leaves the event
          // to reach the panel's own Escape handler in
          // phs-select-input.js, which closes just the panel and returns
          // focus to its trigger. A second Escape then finds focus back
          // on the trigger with its panel closed, and reaches the branch
          // below.
          //
          // This does mean the keypress also reaches phs-navbar.js's own
          // document-level Escape listener for the mobile menu's
          // collapse, an intentional trade-off rather than an oversight:
          // a capture-phase stopPropagation() here would stop the event
          // reaching the tree-select's own listeners too, breaking the
          // very close-just-the-panel behaviour this branch exists for.
          // In practice that listener only acts when the collapse still
          // carries `.show`, which openDrawerFor() already closes before
          // the drawer (and any panel inside it) can open, so this only
          // matters in the degraded case documented there (Bootstrap's
          // JS not loaded), where letting one Escape clear both is a
          // reasonable outcome rather than a bug.
          return;
        }
        // The mobile menu's own collapse can be open behind the drawer. A
        // reader can tap the hamburger, then tap the always-visible
        // Filters control, and phs-navbar.js listens for Escape too, to
        // close that collapse. Stopping the event here, registered below
        // in the capture phase, means the drawer, the topmost open thing,
        // always gets this Escape to itself. The collapse, if it was
        // open, is left for a second Escape to close.
        e.stopPropagation();
        closeDrawer();
        return;
      }
      if (e.key !== "Tab") return;
      var items = Array.prototype.filter.call(
        openDrawer.querySelectorAll(FOCUSABLE),
        function (el) {
          return el.offsetParent !== null;
        },
      );
      if (items.length === 0) return;
      var first = items[0];
      var last = items[items.length - 1];
      if (e.shiftKey && document.activeElement === first) {
        e.preventDefault();
        last.focus();
      } else if (!e.shiftKey && document.activeElement === last) {
        e.preventDefault();
        first.focus();
      }
    }

    function mainOf(sidebar) {
      var grid = gridOf(sidebar);
      return grid ? grid.querySelector("main") : null;
    }

    // The navbar control that opens the drawer sits outside the mobile
    // menu's own collapse (see build_app_core.R), so the two are
    // otherwise unrelated. The collapse's page links do sit in the same
    // area of the screen the drawer opens into. Mirrors phs-navbar.js's
    // own closeNavbar(), which is internal to that file and not
    // reachable from here.
    function closeMobileMenu() {
      var collapse = document.querySelector(".navbar-collapse");
      if (!collapse || !collapse.classList.contains("show")) return;
      if (typeof bootstrap !== "undefined" && bootstrap.Collapse) {
        var bsCollapse = bootstrap.Collapse.getInstance(collapse);
        if (bsCollapse) bsCollapse.hide();
      }
    }

    function openDrawerFor(sidebar) {
      openDrawer = sidebar;
      sidebar.classList.add("phs-filter-sidebar--open");
      sidebar.setAttribute("role", "dialog");
      sidebar.setAttribute("aria-modal", "true");
      sidebar.querySelector(".phs-filter-sidebar__hide-text").classList.add("phs-hidden");
      sidebar.querySelector(".phs-filter-sidebar__close-text").classList.remove("phs-hidden");
      var backdrop = document.createElement("div");
      backdrop.className = "phs-filter-drawer-backdrop";
      backdrop.addEventListener("click", function () {
        closeDrawer();
      });
      document.body.appendChild(backdrop);
      document.body.classList.add("phs-filter-drawer-open");
      syncNavbarControl();
      // Closing the mobile menu avoids two independently-scrolling
      // regions of page links and filters stacked on top of each other.
      // Marking it inert too covers the rare case where it is still
      // showing anyway (closeMobileMenu() is a no-op without Bootstrap's
      // JS loaded). Either way, a screen reader cannot reach the page
      // links behind the drawer, same as it cannot reach <main>.
      closeMobileMenu();
      var collapse = document.querySelector(".navbar-collapse");
      if (collapse) collapse.setAttribute("inert", "");
      var main = mainOf(sidebar);
      if (main) main.setAttribute("inert", "");
      sidebar.querySelector(".phs-filter-sidebar__title").focus();
      // Capture phase, so trapFocus() runs before any other document-level
      // keydown listener sees the key. See the comment inside trapFocus()
      // for how it shares Escape with an open tree-select panel and with
      // the mobile menu's own collapse. A future document keydown
      // listener that also reacts to Escape will not fire while the
      // drawer is open and no tree-select panel inside it is open, by
      // design.
      document.addEventListener("keydown", trapFocus, true);
    }

    // `moveFocusToControl` defaults to true (a click, Escape, or a
    // backdrop tap all want focus back on the navbar control that
    // reopens the drawer). A caller that closes the drawer because the
    // viewport grew past it passes false and places focus itself. The
    // control lives in the navbar's always-visible header row (see
    // build_app_core.R), never inside anything this function or
    // anything else can hide out from under it, so this is the only
    // place focus needs to be sent. No separate fallback is needed for
    // a path that closes the mobile menu at the same time.
    function closeDrawer(moveFocusToControl) {
      if (moveFocusToControl === undefined) moveFocusToControl = true;
      var sidebar = openDrawer;
      if (!sidebar) return;
      openDrawer = null;
      sidebar.classList.remove("phs-filter-sidebar--open");
      sidebar.removeAttribute("role");
      sidebar.removeAttribute("aria-modal");
      sidebar.querySelector(".phs-filter-sidebar__hide-text").classList.remove("phs-hidden");
      sidebar.querySelector(".phs-filter-sidebar__close-text").classList.add("phs-hidden");
      document.querySelectorAll(".phs-filter-drawer-backdrop").forEach(function (b) {
        b.remove();
      });
      document.body.classList.remove("phs-filter-drawer-open");
      document.removeEventListener("keydown", trapFocus, true);
      var main = mainOf(sidebar);
      if (main) main.removeAttribute("inert");
      var collapse = document.querySelector(".navbar-collapse");
      if (collapse) collapse.removeAttribute("inert");
      syncNavbarControl();
      var control = navbarControl();
      if (moveFocusToControl && control) control.focus();
    }

    // 3. Navbar control ----------------------------------------------------------
    // One control, tracking whichever page is open: shown only while that
    // page has a sidebar, aria-controls pointed at it, aria-expanded and the
    // count kept in step with it. Called after anything that could change
    // which sidebar is active or what state it is in.
    function syncNavbarControl() {
      var control = navbarControl();
      if (!control) return;
      var sidebar = activeSidebar();
      if (!sidebar) {
        control.classList.add("phs-hidden");
        control.removeAttribute("aria-controls");
        return;
      }
      control.classList.remove("phs-hidden");
      control.setAttribute("aria-controls", sidebar.id);
      var expanded = NARROW.matches
        ? sidebar.classList.contains("phs-filter-sidebar--open")
        : !sidebar.classList.contains("phs-filter-sidebar--collapsed");
      control.setAttribute("aria-expanded", expanded ? "true" : "false");

      // The visible word and aria-expanded are two halves of one fact, so
      // they are written together here. Every path that opens or closes
      // anything ends in this function, which is what keeps them from
      // drifting apart.
      var action = expanded ? "Hide filters" : "Show filters";
      var labelEl = control.querySelector(".phs-navbar-filters__label");
      if (labelEl) labelEl.textContent = action;

      var count = countFor(sidebar);
      var countEl = control.querySelector(".phs-navbar-filters__count");
      if (countEl) {
        countEl.textContent = count > 0 ? String(count) : "";
        countEl.classList.toggle("phs-hidden", count === 0);
      }
      // The accessible name opens with the same words the label shows, so
      // a reader who says what they see is understood by voice control
      // even at the widths where the label is not rendered.
      control.setAttribute(
        "aria-label",
        count > 0 ? action + ", " + count + " active" : action,
      );
    }

    // Updates the sidebar's own heading count, then the navbar control -
    // which reads whichever sidebar is active, not necessarily this one.
    function updateCount(sidebar) {
      var count = countFor(sidebar);
      sidebar.querySelectorAll(".phs-filter-sidebar__count").forEach(function (el) {
        el.textContent = count > 0 ? String(count) : "";
        el.classList.toggle("phs-hidden", count === 0);
      });
      syncNavbarControl();
    }

    // 5. Footer visibility -------------------------------------------------------
    // The footer renders whenever a panel has any filters, whether or not
    // any of them are currently set, so it can hold nothing but hidden
    // controls. The reset group and the Apply button carry d-none when
    // hidden, and the unsaved line carries phs-hidden. When all three are
    // hidden the footer has nothing to show and is hidden itself, rather
    // than leaving its border and padding around empty space.
    function updateFooter(sidebar) {
      var footer = sidebar.querySelector(".phs-filter-sidebar__footer");
      if (!footer) return;
      var controls = footer.querySelectorAll(
        ".phs-filter-footer-reset-group, .phs-apply-btn, .phs-filter-unsaved",
      );
      var empty = Array.prototype.every.call(controls, function (el) {
        return el.classList.contains("d-none") || el.classList.contains("phs-hidden");
      });
      footer.classList.toggle("phs-filter-sidebar__footer--empty", empty);
    }

    function initSidebar(sidebar) {
      if (sidebar.getAttribute("data-phs-sidebar-init")) return;
      sidebar.setAttribute("data-phs-sidebar-init", "true");
      setCollapsed(sidebar, readCollapsed(), false);
      updateCount(sidebar);
      updateFooter(sidebar);
      // Clear buttons show and hide as filters change, so watching their
      // classes keeps the count right without a message of its own. The
      // same class changes are what the footer's controls toggle, so one
      // observer keeps both in step.
      new MutationObserver(function () {
        updateCount(sidebar);
        updateFooter(sidebar);
      }).observe(sidebar, { subtree: true, attributes: true, attributeFilter: ["class"] });
    }

    function initAll() {
      document.querySelectorAll(".phs-filter-sidebar").forEach(initSidebar);
      syncNavbarControl();
    }

    // Events -------------------------------------------------------------------
    document.addEventListener("click", function (e) {
      var control = e.target.closest(".phs-navbar-filters");
      if (control) {
        var sidebar = activeSidebar();
        if (!sidebar) return;
        if (NARROW.matches) {
          if (openDrawer === sidebar) {
            closeDrawer();
          } else {
            openDrawerFor(sidebar);
          }
        } else {
          var collapsed = sidebar.classList.contains("phs-filter-sidebar--collapsed");
          writeCollapsed(!collapsed);
          setCollapsed(sidebar, !collapsed, true);
        }
        return;
      }
      var hide = e.target.closest(".phs-filter-sidebar__hide");
      if (hide) {
        var target = hide.closest(".phs-filter-sidebar");
        if (NARROW.matches) {
          closeDrawer();
        } else {
          writeCollapsed(true);
          setCollapsed(target, true, true);
        }
        return;
      }
      var reset = e.target.closest(".phs-filter-group__reset");
      if (reset && window.Shiny) {
        Shiny.setInputValue(
          reset.getAttribute("data-shiny-input"),
          reset.getAttribute("data-group"),
          { priority: "event" },
        );
      }
    });

    // Switching page while the drawer is open would otherwise leave its
    // backdrop and the body scroll lock in place until the reader
    // separately clicks the backdrop or presses Escape. The navbar control
    // also has to re-point itself at the page that is now active.
    document.addEventListener("shown.bs.tab", function () {
      closeDrawer();
      syncNavbarControl();
    });

    // A drawer must not survive a page change. The browser's back and
    // forward buttons are a page change too, handled by phs-router.js's
    // own popstate listener (navigateToHash() sends the new page id to
    // the server, which switches the tab through bslib::nav_select()),
    // so this listener closes the drawer on the same event rather than
    // relying on that to also trigger shown.bs.tab above. closeDrawer()
    // is a no-op when nothing is open, and closing twice is harmless on
    // the rare popstate that shown.bs.tab also fires for.
    //
    // No focus argument. This package deliberately does not move focus
    // on navigation (see the routing section of CLAUDE.md), and a back
    // press is navigation. This listener also runs before the router has
    // switched the page, so the control it would focus still belongs to
    // the page being left. A moment later the new page might have no
    // filters, hiding that control and dropping focus to <body>.
    window.addEventListener("popstate", function () {
      closeDrawer(false);
    });

    function onBreakpoint() {
      if (NARROW.matches) {
        // Going narrow hides an expanded sidebar behind the drawer's
        // closed state (fixed, translated off-screen). A control inside
        // it would otherwise lose focus to <body> with no way back, so
        // it is sent to the navbar control that now opens the same sidebar.
        var control = navbarControl();
        document.querySelectorAll(".phs-filter-sidebar").forEach(function (s) {
          if (
            s.contains(document.activeElement) &&
            !s.classList.contains("phs-filter-sidebar--open") &&
            control
          ) {
            control.focus();
          }
        });
      } else {
        // Growing past the drawer breakpoint. closeDrawer() would
        // normally focus the navbar control, which is correct here too,
        // but a control inside the sidebar itself needs its heading
        // instead, the same as any other wide-screen reopen.
        var sidebar = openDrawer;
        closeDrawer(false);
        if (sidebar) {
          var title = sidebar.querySelector(".phs-filter-sidebar__title");
          if (title) title.focus();
        }
      }
      document.querySelectorAll(".phs-filter-sidebar").forEach(function (s) {
        setCollapsed(s, readCollapsed(), false);
      });
      syncNavbarControl();
    }
    if (typeof NARROW.addEventListener === "function") {
      NARROW.addEventListener("change", onBreakpoint);
    } else if (typeof NARROW.addListener === "function") {
      NARROW.addListener(onBreakpoint);
    }

    if (document.readyState === "loading") {
      document.addEventListener("DOMContentLoaded", initAll);
    } else {
      initAll();
    }
    if (window.jQuery) {
      jQuery(document).on("shiny:connected", function () {
        initAll();
        // Registered on every connect, alongside initAll(), rather than
        // once at script evaluation. A dependency-order change could
        // otherwise run this before window.Shiny exists and silently
        // skip it.
        if (window.Shiny) {
          Shiny.addCustomMessageHandler("phs_filter_group_reset_visibility", function (msg) {
            var el = document.getElementById(msg.btn_id);
            if (el) el.classList.toggle("d-none", !msg.show);
          });
        }
      });
      // An output's value can arrive, and change a card's filter caption or
      // a component's own controls, without any class on the sidebar
      // itself changing. The MutationObserver in initSidebar() would miss
      // that. This keeps the navbar control's count right in that case too.
      jQuery(document).on("shiny:value", syncNavbarControl);
    }
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-filter-sidebar] init failed:", _phs_err);
    }
  }
})();
