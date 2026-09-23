/**
 * PHS Filter Sidebar
 *
 * Behaviour for the page filter sidebar:
 *   1. Collapse to a tab on wide screens, remembered for the session.
 *   2. Drawer below 992px, with focus kept inside and returned on close.
 *   3. Active filter counts on the heading, tab and drawer button.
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
    function drawerButtons(sidebar) {
      return document.querySelectorAll(
        '.phs-filter-drawer-toggle[aria-controls="' + sidebar.id + '"]',
      );
    }

    // 1. Collapse --------------------------------------------------------------
    function setCollapsed(sidebar, collapsed, moveFocus) {
      if (NARROW.matches) collapsed = false;
      sidebar.classList.toggle("phs-filter-sidebar--collapsed", collapsed);
      var grid = gridOf(sidebar);
      if (grid) grid.classList.toggle("phs-page-grid--filters-collapsed", collapsed);
      var hide = sidebar.querySelector(".phs-filter-sidebar__hide");
      var tab = sidebar.querySelector(".phs-filter-sidebar__tab");
      if (hide) hide.setAttribute("aria-expanded", collapsed ? "false" : "true");
      if (tab) tab.setAttribute("aria-expanded", collapsed ? "false" : "true");
      if (moveFocus) {
        if (collapsed && tab) tab.focus();
        if (!collapsed) sidebar.querySelector(".phs-filter-sidebar__title").focus();
      }
    }

    // 2. Drawer ----------------------------------------------------------------
    var openDrawer = null;

    function trapFocus(e) {
      if (!openDrawer) return;
      if (e.key === "Escape") {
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

    function openDrawerFor(sidebar) {
      openDrawer = sidebar;
      sidebar.classList.add("phs-filter-sidebar--open");
      sidebar.setAttribute("role", "dialog");
      sidebar.setAttribute("aria-modal", "true");
      sidebar.querySelector(".phs-filter-sidebar__hide-text").classList.add("phs-hidden");
      sidebar.querySelector(".phs-filter-sidebar__close-text").classList.remove("phs-hidden");
      var backdrop = document.createElement("div");
      backdrop.className = "phs-filter-drawer-backdrop";
      backdrop.addEventListener("click", closeDrawer);
      document.body.appendChild(backdrop);
      document.body.classList.add("phs-filter-drawer-open");
      drawerButtons(sidebar).forEach(function (b) {
        b.setAttribute("aria-expanded", "true");
      });
      // A screen reader can otherwise still read the page behind the
      // drawer even though it is visually and functionally covered.
      var main = mainOf(sidebar);
      if (main) main.setAttribute("inert", "");
      sidebar.querySelector(".phs-filter-sidebar__title").focus();
      document.addEventListener("keydown", trapFocus);
    }

    // `moveFocusToToggle` defaults to true (a click or Escape wants focus
    // back on the control that reopens the drawer). Callers that close
    // the drawer because the viewport grew past it - where that toggle
    // is display:none - pass false and place focus themselves.
    function closeDrawer(moveFocusToToggle) {
      if (moveFocusToToggle === undefined) moveFocusToToggle = true;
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
      document.removeEventListener("keydown", trapFocus);
      var main = mainOf(sidebar);
      if (main) main.removeAttribute("inert");
      var buttons = drawerButtons(sidebar);
      buttons.forEach(function (b) {
        b.setAttribute("aria-expanded", "false");
      });
      if (moveFocusToToggle && buttons.length) buttons[0].focus();
    }

    // 3. Counts ----------------------------------------------------------------
    function updateCount(sidebar) {
      var count = sidebar.querySelectorAll(".phs-filter-clear-btn:not(.d-none)").length;
      var targets = Array.prototype.slice.call(
        sidebar.querySelectorAll(".phs-filter-sidebar__count"),
      );
      drawerButtons(sidebar).forEach(function (b) {
        var c = b.querySelector(".phs-filter-sidebar__count");
        if (c) targets.push(c);
      });
      targets.forEach(function (el) {
        el.textContent = count > 0 ? String(count) : "";
        el.classList.toggle("phs-hidden", count === 0);
      });
      var tab = sidebar.querySelector(".phs-filter-sidebar__tab");
      if (tab) {
        tab.setAttribute(
          "aria-label",
          count > 0 ? "Show filters, " + count + " active" : "Show filters",
        );
      }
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
    }

    // Events -------------------------------------------------------------------
    document.addEventListener("click", function (e) {
      var hide = e.target.closest(".phs-filter-sidebar__hide");
      if (hide) {
        var sidebar = hide.closest(".phs-filter-sidebar");
        if (NARROW.matches) {
          closeDrawer();
        } else {
          writeCollapsed(true);
          setCollapsed(sidebar, true, true);
        }
        return;
      }
      var tab = e.target.closest(".phs-filter-sidebar__tab");
      if (tab) {
        writeCollapsed(false);
        setCollapsed(tab.closest(".phs-filter-sidebar"), false, true);
        return;
      }
      var toggle = e.target.closest(".phs-filter-drawer-toggle");
      if (toggle) {
        var target = document.getElementById(toggle.getAttribute("aria-controls"));
        if (target) openDrawerFor(target);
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
    // separately clicks the backdrop or presses Escape.
    document.addEventListener("shown.bs.tab", function () {
      closeDrawer();
    });

    function onBreakpoint() {
      if (NARROW.matches) {
        // Going narrow hides an expanded sidebar behind the drawer's
        // closed state (fixed, translated off-screen). A control inside
        // it would otherwise lose focus to <body> with no way back —
        // send it to the drawer toggle that now opens the same sidebar.
        document.querySelectorAll(".phs-filter-sidebar").forEach(function (s) {
          if (
            s.contains(document.activeElement) &&
            !s.classList.contains("phs-filter-sidebar--open")
          ) {
            var toggle = drawerButtons(s)[0];
            if (toggle) toggle.focus();
          }
        });
      } else {
        // Growing past the drawer breakpoint. closeDrawer() would
        // normally focus the drawer toggle button, but that button is
        // display:none at this width, so the focus would otherwise
        // drop to <body>. Send it to the sidebar's own heading instead.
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
        // once at script evaluation - a dependency-order change could
        // otherwise run this before window.Shiny exists and silently
        // skip it.
        if (window.Shiny) {
          Shiny.addCustomMessageHandler("phs_filter_group_reset_visibility", function (msg) {
            var el = document.getElementById(msg.btn_id);
            if (el) el.classList.toggle("d-none", !msg.show);
          });
        }
      });
    }
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-filter-sidebar] init failed:", _phs_err);
    }
  }
})();
