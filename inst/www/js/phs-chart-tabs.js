/**
 * PHS Chart Tabs
 *
 * DataTables cannot measure column widths when a table is created inside a
 * hidden tab pane, so the columns are adjusted each time a tab is shown.
 */
(function () {
  "use strict";

  try {
    document.addEventListener("shown.bs.tab", function (e) {
      var targetSel = e.target.getAttribute("data-bs-target");
      if (!targetSel) return;
      var pane = document.querySelector(targetSel);
      if (!pane || !window.jQuery || !jQuery.fn.DataTable) return;
      pane.querySelectorAll("table.dataTable").forEach(function (tbl) {
        if (jQuery.fn.DataTable.isDataTable(tbl)) {
          jQuery(tbl).DataTable().columns.adjust().draw(false);
        }
      });
    });
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-chart-tabs] init failed:", _phs_err);
    }
  }
})();
