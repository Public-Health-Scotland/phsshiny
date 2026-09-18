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
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-busy-state] init failed:", _phs_err);
    }
  }
})();
