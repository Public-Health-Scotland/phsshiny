/**
 * PHS busy state
 *
 * Shiny adds `.recalculating` to every output a change will affect as
 * soon as the change arrives, then recomputes those outputs one at a
 * time, firing `shiny:recalculating` and `shiny:recalculated` around each.
 * The stylesheet fades what has the class. This script tells assistive
 * technology the same thing by setting `aria-busy` on the card an output
 * sits in, because the card is the unit a reader understands, not the
 * inner output element.
 *
 * A card is busy while any output in it that a reader can see carries the
 * class. Deciding from the class, rather than from the event for the one
 * output computing at that moment, marks every card that is about to
 * change, and the stylesheet's busy bar keys on the same attribute, so
 * the two cannot disagree.
 */

(function () {
  "use strict";

  try {
    function busyRegion(el) {
      if (!el || !el.closest) return null;
      return el.closest(".phs-card, .phs-kpi-card") || el;
    }

    // An output in a tab nobody has opened keeps its class until the tab
    // is shown, because Shiny does not recompute what cannot be seen. It
    // is not counted, or its card would stay busy after everything
    // visible had finished. Download links are outputs too, but nothing
    // about them recomputes on a change.
    function visiblyRecalculating(region) {
      var faded = region.querySelectorAll(".shiny-bound-output.recalculating");
      if (
        region.matches &&
        region.matches(".shiny-bound-output.recalculating")
      ) {
        faded = Array.prototype.concat.call(
          [region],
          Array.prototype.slice.call(faded),
        );
      }
      return Array.prototype.some.call(faded, function (el) {
        return (
          !el.classList.contains("shiny-download-link") &&
          el.getClientRects().length > 0
        );
      });
    }

    function refresh(el) {
      var region = busyRegion(el);
      if (!region) return;
      // Once the connection has gone nothing can finish recomputing, so a
      // disconnected page shows no card as busy (see phs-disconnect.js).
      var disconnected =
        document.documentElement.classList.contains("phs-disconnected");
      if (!disconnected && visiblyRecalculating(region)) {
        region.setAttribute("aria-busy", "true");
      } else {
        region.removeAttribute("aria-busy");
      }
    }

    // The class changes are what the reader sees, so they are what is
    // watched. Every other class change on the page is passed over at the
    // first check, so the cost stays small on a page of busy tables.
    var observer = new MutationObserver(function (mutations) {
      mutations.forEach(function (m) {
        var el = m.target;
        if (el.classList && el.classList.contains("shiny-bound-output")) {
          refresh(el);
        }
      });
    });

    function observe() {
      observer.observe(document.body, {
        subtree: true,
        attributes: true,
        attributeFilter: ["class"],
      });
    }

    if (document.body) {
      observe();
    } else {
      document.addEventListener("DOMContentLoaded", observe);
    }

    // The events settle a card whose output became visible or finished
    // without its class changing, such as a data tab opened while faded.
    $(document).on(
      "shiny:recalculating shiny:recalculated shiny:value shiny:error",
      function (e) {
        var target = e.target;
        setTimeout(function () {
          refresh(target);
        }, 0);
      },
    );

    // A tab inside a card, such as a chart's data tab, changes which of
    // the card's outputs can be seen.
    $(document).on("shown.bs.tab", function (e) {
      refresh(e.target);
    });

    // A placeholder stands in for an output that has never rendered.
    // The first time that output produces a value the placeholder has
    // done its job and is removed, so a later recompute shows the fade
    // over real content rather than a second placeholder.
    function clearSkeleton(el) {
      if (!el || !el.id) return;
      var skeleton = document.querySelector(
        '[data-phs-skeleton-for="' + el.id + '"]',
      );
      if (skeleton && skeleton.parentNode) {
        skeleton.parentNode.removeChild(skeleton);
      }
    }

    $(document).on("shiny:value", function (e) {
      clearSkeleton(e.target);
    });

    $(document).on("shiny:error", function (e) {
      clearSkeleton(e.target);
    });
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-busy-state] init failed:", _phs_err);
    }
  }
})();
