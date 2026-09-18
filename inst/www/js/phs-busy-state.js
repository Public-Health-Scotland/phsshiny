/**
 * PHS busy state
 *
 * Shiny adds `.recalculating` to an output while its value is being
 * recomputed and fires `shiny:recalculating` and `shiny:recalculated` on
 * it. The stylesheet handles what sighted readers see. This script tells
 * assistive technology the same thing by setting `aria-busy` on the card
 * the output sits in, because the card is the unit a reader understands,
 * not the inner output element.
 */

(function () {
  "use strict";

  try {
    function busyRegion(el) {
      if (!el || !el.closest) return null;
      return el.closest(".phs-card, .phs-kpi-card") || el;
    }

    $(document).on("shiny:recalculating", function (e) {
      var region = busyRegion(e.target);
      if (region) region.setAttribute("aria-busy", "true");
    });

    $(document).on("shiny:recalculated", function (e) {
      var region = busyRegion(e.target);
      if (region) region.removeAttribute("aria-busy");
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
