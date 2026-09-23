/**
 * PHS Chart Export
 *
 * Writes a plotly chart to an image file in the reader's browser. Plotly has
 * already drawn the chart there, so no server time, headless browser or
 * document converter is needed, and the file matches what the reader sees.
 *
 * Usage: a button carrying data-phs-plotly-export="<chart output id>" and
 * data-phs-export-filename="<file stem>". The date is added here, at the
 * moment of export, so a long-running app never stamps a stale date.
 */
(function () {
  "use strict";

  try {
    function dateStamp() {
      var d = new Date();
      var pad = function (n) {
        return (n < 10 ? "0" : "") + n;
      };
      return "" + d.getFullYear() + pad(d.getMonth() + 1) + pad(d.getDate());
    }

    function exportChart(button) {
      var chart = document.getElementById(
        button.getAttribute("data-phs-plotly-export"),
      );
      // A chart showing the "no data" message has no plotly layout to export.
      if (!chart || !chart._fullLayout || !window.Plotly) return;

      var stem = button.getAttribute("data-phs-export-filename") || "chart";
      button.disabled = true;
      window.Plotly.downloadImage(chart, {
        format: "png",
        filename: stem + "_" + dateStamp(),
        width: chart._fullLayout.width,
        height: chart._fullLayout.height,
        // Twice the on-screen size keeps text sharp in documents and slides.
        scale: 2,
      })
        .catch(function (err) {
          if (window.console && console.error) {
            console.error("[phsshiny:phs-chart-export] export failed:", err);
          }
        })
        .then(function () {
          button.disabled = false;
        });
    }

    // Event delegation, so charts rendered after load are covered too.
    document.addEventListener("click", function (e) {
      var button = e.target.closest("[data-phs-plotly-export]");
      if (button) exportChart(button);
    });
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-chart-export] init failed:", _phs_err);
    }
  }
})();
