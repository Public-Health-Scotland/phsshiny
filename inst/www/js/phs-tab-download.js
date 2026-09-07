/**
 * PHS Tab-Download Button Toggle
 *
 * Automatically toggles download buttons when switching between Chart/Data tabs.
 * Uses event delegation on [data-phs-tab-download] containers instead of
 * per-instance script injection.
 *
 * Usage: Add data-phs-tab-download attribute to the chart container div.
 * The container must have child elements with data-phs-download-chart and
 * data-phs-download-data attributes on the download buttons.
 */
(function () {
  "use strict";

  try {
    function toggleButtons(container) {
      var activeTab = container.querySelector(".nav-link.active");
      if (!activeTab) return;

      var tabText = activeTab.textContent.trim();
      var chartBtn = container.querySelector("[data-phs-download-chart]");
      var dataBtn = container.querySelector("[data-phs-download-data]");

      if (chartBtn)
        chartBtn.classList.toggle("phs-hidden", tabText !== "Chart");
      if (dataBtn) dataBtn.classList.toggle("phs-hidden", tabText !== "Data");
    }

    // Event delegation: listen for Bootstrap tab shown events
    document.addEventListener("shown.bs.tab", function (e) {
      var container = e.target.closest("[data-phs-tab-download]");
      if (container) toggleButtons(container);
    });

    // DataTables cannot measure column widths when initialised inside a hidden
    // container (display:none tab pane). Adjust + redraw whenever a tab is shown.
    document.addEventListener("shown.bs.tab", function (e) {
      var targetSel = e.target.getAttribute("data-bs-target");
      if (!targetSel) return;
      var pane = document.querySelector(targetSel);
      if (!pane) return;
      pane.querySelectorAll("table.dataTable").forEach(function (tbl) {
        if ($.fn.DataTable.isDataTable(tbl)) {
          $(tbl).DataTable().columns.adjust().draw(false);
        }
      });
    });

    // Initial toggle on DOM ready
    document.addEventListener("DOMContentLoaded", function () {
      document
        .querySelectorAll("[data-phs-tab-download]")
        .forEach(toggleButtons);
    });

    // Re-toggle after Shiny reconnects (tab content may have re-rendered)
    if (typeof Shiny !== "undefined") {
      $(document).on("shiny:connected", function () {
        document
          .querySelectorAll("[data-phs-tab-download]")
          .forEach(toggleButtons);
      });
    }
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-tab-download] init failed:", _phs_err);
    }
  }
})();
