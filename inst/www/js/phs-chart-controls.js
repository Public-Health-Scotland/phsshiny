/**
 * phs-chart-controls.js
 *
 * Toggle handler for the chart card's collapsible Controls.
 * Implements the W3C ARIA "disclosure" pattern:
 *
 *   <button aria-expanded="false" aria-controls="panel-id">Controls</button>
 *   <div id="panel-id" role="region" hidden>...</div>
 *
 * The trigger lives in the chart header (right-aligned next to the
 * title); the panel is a sibling of the header in the card body. Both
 * carry stable IDs so they can sit anywhere in the DOM and ARIA still
 * links them.
 *
 * Toggling: flip `aria-expanded` on the trigger, add/remove `hidden`
 * on the panel. Screen readers re-announce the trigger's expanded
 * state on state change.
 *
 * Keyboard support: the trigger is a real <button>, so Tab + Enter /
 * Space work natively. Esc closes the panel and returns focus to the
 * trigger - matches the disclosure pattern's expected behaviour.
 *
 * Wired as a delegated `click` listener on `document` so it works for
 * any number of charts on the page (including charts added later via
 * Shiny output updates).
 */
(function () {
  "use strict";

  try {
    // Toggle a single chart's controls disclosure.
    function toggleChartControls(trigger) {
      var panelId = trigger.getAttribute("aria-controls");
      if (!panelId) return;
      var panel = document.getElementById(panelId);
      if (!panel) return;

      var expanded = trigger.getAttribute("aria-expanded") === "true";
      var nextExpanded = !expanded;

      trigger.setAttribute("aria-expanded", String(nextExpanded));
      if (nextExpanded) {
        panel.removeAttribute("hidden");
      } else {
        panel.setAttribute("hidden", "");
      }
    }

    // Click on the trigger toggles the panel.
    document.addEventListener("click", function (event) {
      var trigger = event.target.closest(".phs-chart-controls-trigger");
      if (!trigger) return;
      event.preventDefault();
      toggleChartControls(trigger);
    });

    // Esc inside an open panel closes the panel and returns focus to the
    // trigger - matches the W3C disclosure pattern. Keyboard users
    // navigating inside the open panel can collapse it without leaving
    // the keyboard.
    document.addEventListener("keydown", function (event) {
      if (event.key !== "Escape") return;
      var panel = event.target.closest(".phs-chart-controls-panel");
      if (!panel || panel.hasAttribute("hidden")) return;
      var triggerId = panel.getAttribute("aria-labelledby");
      if (!triggerId) return;
      var trigger = document.getElementById(triggerId);
      if (!trigger) return;
      toggleChartControls(trigger);
      trigger.focus();
    });
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-chart-controls] init failed:", _phs_err);
    }
  }
})();
