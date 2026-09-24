/**
 * PHS disconnect
 *
 * When the connection to the server drops, Shiny fires
 * `shiny:disconnected` and lays a grey sheet over the page. The sheet
 * takes no clicks, so the page underneath still scrolls and its tables
 * still sort, but the grey drops every colour below readable contrast and
 * tells a screen reader nothing. The stylesheet hides it, and this script
 * shows a banner in its place saying what still works and what needs a
 * reload.
 *
 * Anything that needs the server is frozen at the same moment. A filter
 * that still moves but changes nothing would leave the figures on screen
 * under a setting they no longer match, so control panels, forms,
 * downloads and buttons stop taking input. Frozen controls are disabled
 * rather than hidden, so a screen reader still reads them, with their
 * values, as unavailable, and can still tell what the figures were
 * filtered by. Moving between pages already drawn still works, so the
 * navigation is left alone.
 *
 * Shiny reconnects by itself when an application allows it, and fires
 * `shiny:connected` when it does. Everything done here is recorded on the
 * element it was done to and undone then.
 */

(function () {
  "use strict";

  try {
    var FROZEN = "data-phs-frozen";

    function template() {
      var t = document.getElementById("phs-disconnect-content");
      return t && t.content ? t.content : null;
    }

    function copyOf(selector) {
      var t = template();
      var el = t && t.querySelector(selector);
      return el ? el.cloneNode(true) : null;
    }

    // Leaves alone the navigation, which still moves between pages already
    // drawn, and the banner, whose button is the way back.
    function exempt(el) {
      return !!el.closest(".navbar, .phs-disconnect-banner");
    }

    var NATIVE = "button, input, select, textarea";
    var notes = 0;

    // A native control announces itself as unavailable once disabled. One
    // that was disabled already stays that way on reconnection, so only
    // those disabled here are marked.
    function disable(el) {
      if (el.disabled || el.hasAttribute(FROZEN)) return;
      el.setAttribute(FROZEN, "control");
      el.disabled = true;
    }

    // Anything else that takes focus leaves the tab order and is announced
    // as unavailable, since it has no disabled state of its own.
    function unfocus(el) {
      if (el.hasAttribute(FROZEN) || el.getAttribute("tabindex") === "-1") {
        return;
      }
      el.setAttribute(FROZEN, "focus");
      el.dataset.phsTabindex = el.getAttribute("tabindex") || "";
      el.setAttribute("tabindex", "-1");
      el.setAttribute("aria-disabled", "true");
    }

    function freezeRegion(el) {
      if (el.hasAttribute(FROZEN) || exempt(el)) return;
      el.setAttribute(FROZEN, "region");
      el.querySelectorAll(NATIVE).forEach(disable);
      el.querySelectorAll("a[href], [tabindex]").forEach(function (f) {
        if (!f.matches(NATIVE)) unfocus(f);
      });
      if (
        el.classList.contains("phs-control-panel") ||
        el.classList.contains("phs-filter-sidebar")
      ) {
        var note = copyOf(".phs-disconnect-paused");
        if (note) {
          notes += 1;
          note.id = "phs-disconnect-paused-" + notes;
          el.parentNode.insertBefore(note, el);
          // The panel points assistive technology at the note saying why
          // its controls are unavailable.
          el.dataset.phsDescribedby = el.getAttribute("aria-describedby") || "";
          el.setAttribute(
            "aria-describedby",
            (el.dataset.phsDescribedby + " " + note.id).trim(),
          );
        }
      }
    }

    // A frozen link keeps its pointer events, so the cursor over it can say
    // it is unavailable, and its clicks are stopped here instead.
    function freezeLink(el) {
      if (el.hasAttribute(FROZEN) || exempt(el)) return;
      el.setAttribute(FROZEN, "link");
      el.dataset.phsTabindex = el.getAttribute("tabindex") || "";
      el.setAttribute("aria-disabled", "true");
      el.setAttribute("tabindex", "-1");
    }

    function blockFrozenClicks(e) {
      var frozen =
        e.target.closest &&
        e.target.closest('[data-phs-frozen="link"], [data-phs-frozen="focus"]');
      if (frozen) {
        e.preventDefault();
        e.stopImmediatePropagation();
      }
    }

    function freezeControl(el) {
      if (el.hasAttribute(FROZEN) || exempt(el)) return;
      if (el.matches(NATIVE)) {
        disable(el);
      } else {
        // A custom control built from plain elements is frozen through
        // the native controls inside it.
        freezeRegion(el);
      }
    }

    function freeze() {
      document
        .querySelectorAll(".phs-control-panel, .phs-filter-sidebar, .phs-form")
        .forEach(freezeRegion);
      document.querySelectorAll(".shiny-download-link").forEach(freezeLink);
      document
        .querySelectorAll(
          ".shiny-bound-input, .action-button, .phs-chart-controls-trigger, [data-phs-export]",
        )
        .forEach(freezeControl);
    }

    function thaw() {
      document.querySelectorAll("[" + FROZEN + "]").forEach(function (el) {
        var kind = el.getAttribute(FROZEN);
        if (kind === "control") {
          el.disabled = false;
        } else if (kind === "link" || kind === "focus") {
          el.removeAttribute("aria-disabled");
          if (el.dataset.phsTabindex) {
            el.setAttribute("tabindex", el.dataset.phsTabindex);
          } else {
            el.removeAttribute("tabindex");
          }
          delete el.dataset.phsTabindex;
        } else if (kind === "region" && "phsDescribedby" in el.dataset) {
          if (el.dataset.phsDescribedby) {
            el.setAttribute("aria-describedby", el.dataset.phsDescribedby);
          } else {
            el.removeAttribute("aria-describedby");
          }
          delete el.dataset.phsDescribedby;
        }
        el.removeAttribute(FROZEN);
      });
      document.querySelectorAll(".phs-disconnect-paused").forEach(function (n) {
        n.remove();
      });
    }

    // A placeholder stands in for data that has not arrived, and after
    // disconnection it never will. It stops moving and says so.
    function markPlaceholders() {
      document.querySelectorAll(".phs-skeleton").forEach(function (s) {
        if (s.classList.contains("phs-skeleton--unavailable")) return;
        s.classList.add("phs-skeleton--unavailable");
        var message = copyOf(".phs-skeleton-unavailable");
        if (message) s.appendChild(message);
      });
    }

    function unmarkPlaceholders() {
      document
        .querySelectorAll(".phs-skeleton--unavailable")
        .forEach(function (s) {
          s.classList.remove("phs-skeleton--unavailable");
          s.querySelectorAll(".phs-skeleton-unavailable").forEach(function (m) {
            m.remove();
          });
        });
    }

    function showBanner() {
      var banner = document.getElementById("phs-disconnect-banner");
      if (!banner || banner.childElementCount > 0) return;
      var inner = copyOf(".phs-disconnect-banner__inner");
      if (inner) banner.appendChild(inner);
    }

    function hideBanner() {
      var banner = document.getElementById("phs-disconnect-banner");
      if (banner) banner.replaceChildren();
    }

    $(document).on("shiny:disconnected", function () {
      document.documentElement.classList.add("phs-disconnected");
      // Nothing can finish recomputing now, so no card is left promising
      // that it will.
      document.querySelectorAll("[aria-busy='true']").forEach(function (el) {
        el.removeAttribute("aria-busy");
      });
      showBanner();
      freeze();
      markPlaceholders();
    });

    // Fired on the first connection too, when there is nothing to undo.
    $(document).on("shiny:connected", function () {
      if (!document.documentElement.classList.contains("phs-disconnected")) {
        return;
      }
      document.documentElement.classList.remove("phs-disconnected");
      hideBanner();
      thaw();
      unmarkPlaceholders();
    });

    document.addEventListener("click", blockFrozenClicks, true);

    // Reloading keeps the address, which carries the page, and a session
    // opened on a page renders it first, so the reader lands where they
    // were.
    $(document).on("click", ".phs-disconnect-banner__reload", function () {
      window.location.reload();
    });
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-disconnect] init failed:", _phs_err);
    }
  }
})();
