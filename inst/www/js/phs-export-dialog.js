/**
 * PHS Export Dialog
 *
 * One dialog serves every chart and table Download button. Plotly images are
 * written in the browser. Everything else is prepared by the server first
 * (input "phs_export_prepare", reply message "phs-export-ready") and fetched
 * through the component's hidden download link only after the reply, so the
 * file previewed is always the file saved.
 */
(function () {
  "use strict";

  try {
    var DIALOG_ID = "phs-export-dialog";
    var DEBOUNCE_MS = 400;
    var MIN_SIZE = 300;
    var MAX_SIZE = 4000;
    var PRESETS = {
      document: [1600, 900],
      slide: [1920, 1080],
      square: [1080, 1080],
    };
    var MIME = {
      png: "image/png",
      svg: "image/svg+xml",
      csv: "text/csv",
      xlsx: "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    };

    var state = {
      trigger: null,
      request: 0,
      blob: null,
      objectUrl: null,
      timer: null,
    };

    function dialog() {
      return document.getElementById(DIALOG_ID);
    }
    function q(sel) {
      return dialog().querySelector(sel);
    }
    function attr(name) {
      return state.trigger.getAttribute("data-phs-export-" + name) || "";
    }
    function kind() {
      return attr("kind");
    }
    function componentId() {
      return state.trigger.getAttribute("data-phs-export");
    }
    function checked(name) {
      var input = q('input[name="phs-export-' + name + '"]:checked');
      return input ? input.value : null;
    }
    function setChecked(name, value) {
      var input = q('input[name="phs-export-' + name + '"][value="' + value + '"]');
      if (input) input.checked = true;
    }
    function show(field, visible) {
      var el = q('[data-phs-export-field="' + field + '"]');
      if (el) el.classList.toggle("phs-hidden", !visible);
    }
    function dateStamp() {
      var d = new Date();
      var pad = function (n) {
        return (n < 10 ? "0" : "") + n;
      };
      return "" + d.getFullYear() + pad(d.getMonth() + 1) + pad(d.getDate());
    }
    function stem(value) {
      return (value || "").replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 100);
    }
    function clamp(n) {
      n = Math.round(Number(n));
      if (!isFinite(n)) return null;
      return Math.min(MAX_SIZE, Math.max(MIN_SIZE, n));
    }
    // Clamps a size field's own value and writes the clamped number back
    // into it, so a reader who typed 5000 sees 4000 rather than a preview
    // silently made at a size the field no longer shows.
    function clampField(el) {
      var value = clamp(el.value);
      if (value !== null && String(value) !== el.value) {
        el.value = value;
      }
      return value;
    }
    function setStatus(text) {
      q(".phs-export-status").textContent = text;
    }
    function setSaveEnabled(enabled) {
      q(".phs-export-save").disabled = !enabled;
    }
    function disconnected() {
      return document.documentElement.classList.contains("phs-disconnected");
    }

    function screenSize() {
      var el = document.getElementById(componentId());
      if (el && el._fullLayout) {
        return [clamp(el._fullLayout.width), clamp(el._fullLayout.height)];
      }
      var img = el && el.querySelector("img");
      var box = img || el;
      if (box && box.offsetWidth) {
        return [clamp(box.offsetWidth), clamp(box.offsetHeight)];
      }
      return PRESETS.document;
    }

    function readSettings() {
      var what = kind() === "table" ? "data" : checked("what");
      var preset = q("#phs-export-size").value;
      var size;
      if (preset === "custom") {
        size = [clampField(q("#phs-export-width")), clampField(q("#phs-export-height"))];
      } else if (preset === "screen") {
        size = screenSize();
      } else {
        size = PRESETS[preset];
      }
      return {
        what: what,
        format: what === "image" ? checked("image-format") : checked("data-format"),
        width: size[0],
        height: size[1],
        annotate: q("#phs-export-annotate").checked,
        rows: checked("rows") || "shown",
        filename: stem(q("#phs-export-filename").value) || "download",
      };
    }

    function updateFields() {
      var isChart = kind() === "chart";
      var what = isChart ? checked("what") : "data";
      var image = what === "image";
      show("what", isChart);
      show("image-format", image);
      show("data-format", !image);
      show("size", image);
      show("annotate", image);
      show("rows", !image);
      q(".phs-export-custom-size").classList.toggle(
        "phs-hidden",
        q("#phs-export-size").value !== "custom",
      );
      var svgOk = attr("svg") === "true" || attr("engine") === "plotly";
      q("#phs-export-image-format-svg").closest(".form-check").classList.toggle("phs-hidden", !svgOk);
      q("#phs-export-rows-all").closest(".form-check").classList.toggle(
        "phs-hidden",
        attr("all-rows") !== "true",
      );
      q(".phs-export-extension").textContent = "." + readSettings().format;
    }

    function clearPreview() {
      if (state.objectUrl) URL.revokeObjectURL(state.objectUrl);
      state.objectUrl = null;
      state.blob = null;
      q(".phs-export-preview-body").replaceChildren();
    }

    function previewImage(blob) {
      state.blob = blob;
      state.objectUrl = URL.createObjectURL(blob);
      var img = document.createElement("img");
      img.src = state.objectUrl;
      img.alt = attr("alt") || attr("title") || "Chart preview";
      img.className = "phs-export-preview-image";
      q(".phs-export-preview-body").replaceChildren(img);
    }

    function previewTable(preview) {
      var table = document.createElement("table");
      table.className = "table table-sm phs-export-preview-table";
      var caption = document.createElement("caption");
      caption.textContent =
        "First " + preview.rows.length + " of " + preview.total + " rows";
      table.appendChild(caption);
      var head = table.createTHead().insertRow();
      preview.columns.forEach(function (c) {
        var th = document.createElement("th");
        th.scope = "col";
        th.textContent = c;
        head.appendChild(th);
      });
      var body = table.createTBody();
      preview.rows.forEach(function (r) {
        var tr = body.insertRow();
        r.forEach(function (v) {
          tr.insertCell().textContent = v;
        });
      });
      q(".phs-export-preview-body").replaceChildren(table);
    }

    function captionText() {
      var card = state.trigger.closest(".card");
      var cap = card && card.querySelector(".phs-component-filter-caption");
      return cap ? cap.textContent.replace(/\s+/g, " ").trim() : "";
    }

    function escapePlotly(text) {
      return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function plotlyImage(settings) {
      var gd = document.getElementById(componentId());
      if (!gd || !gd._fullLayout || !window.Plotly) {
        return Promise.reject(new Error("The chart has not been drawn yet."));
      }
      var layout = JSON.parse(JSON.stringify(gd.layout || {}));
      if (settings.annotate) {
        var title = "<b>" + escapePlotly(attr("title")) + "</b>";
        if (attr("subtitle")) title += "<br><sup>" + escapePlotly(attr("subtitle")) + "</sup>";
        layout.title = { text: title, x: 0, xanchor: "left" };
        var lines = [];
        if (attr("source")) lines.push("Source: " + escapePlotly(attr("source")) + ".");
        if (captionText()) lines.push(escapePlotly(captionText()) + ".");
        lines.push("Exported " + new Date().toLocaleDateString("en-GB", {
          day: "numeric", month: "long", year: "numeric",
        }) + ".");
        layout.annotations = (layout.annotations || []).concat([{
          text: lines.join("<br>"),
          xref: "paper", yref: "paper", x: 0, y: 0,
          xanchor: "left", yanchor: "top", yshift: -50,
          showarrow: false, align: "left", font: { size: 11 },
        }]);
        layout.margin = Object.assign({}, layout.margin, {
          t: 90,
          b: 70 + 16 * lines.length,
        });
      }
      return window.Plotly.toImage(
        { data: gd.data, layout: layout },
        {
          format: settings.format,
          width: settings.width,
          height: settings.height,
          scale: settings.format === "png" ? 2 : 1,
        },
      ).then(function (url) {
        return fetch(url).then(function (r) {
          return r.blob();
        });
      });
    }

    // Takes the request number render() already reserved, rather than
    // minting its own, so a plotly render and a server render never share
    // one number and the reply is matched against the number actually sent.
    function serverFile(request, settings) {
      if (!window.Shiny) {
        return Promise.reject(new Error("The connection to the app has been lost."));
      }
      return new Promise(function (resolve, reject) {
        state.pending = { request: request, resolve: resolve, reject: reject };
        Shiny.setInputValue(
          "phs_export_prepare",
          { request_id: request, component: componentId(), settings: settings },
          { priority: "event" },
        );
      });
    }

    function onReady(msg) {
      var pending = state.pending;
      if (!pending || msg.request_id !== pending.request) return;
      state.pending = null;
      if (!msg.ok) {
        pending.reject(new Error(msg.message));
        return;
      }
      var link = document.getElementById(componentId() + "_export");
      var href = link && link.getAttribute("href");
      if (!href) {
        pending.reject(new Error("The download is not ready yet. Try again."));
        return;
      }
      fetch(link.href)
        .then(function (r) {
          if (!r.ok) throw new Error("The file could not be fetched.");
          return r.blob();
        })
        .then(function (blob) {
          pending.resolve({ blob: blob, msg: msg });
        })
        .catch(pending.reject);
    }

    function render() {
      // One counter for both paths, incremented unconditionally, so a
      // plotly render and a server render can never share a number and an
      // older reply can never be mistaken for the current one.
      state.request += 1;
      var request = state.request;
      var settings = readSettings();
      clearPreview();
      setSaveEnabled(false);

      if (disconnected()) {
        setStatus("The connection to the app has been lost.");
        return;
      }
      setStatus("Preparing preview…");

      var job;
      if (settings.what === "image" && attr("engine") === "plotly") {
        job = plotlyImage(settings).then(function (blob) {
          return { blob: blob, msg: null };
        });
      } else {
        job = serverFile(request, settings);
      }

      job
        .then(function (result) {
          if (state.request !== request) return;
          if (settings.what === "image") {
            previewImage(result.blob);
          } else {
            state.blob = result.blob;
            previewTable(result.msg.preview);
            updateRowCounts(result.msg.row_counts);
          }
          if (result.msg && result.msg.rows === 0) {
            setStatus("No rows match the current filters.");
            return;
          }
          setSaveEnabled(true);
          setStatus("Ready");
        })
        .catch(function (err) {
          if (state.request !== request) return;
          setStatus(err.message);
        });
    }

    function updateRowCounts(counts) {
      if (!counts) return;
      var shown = q('label[for="phs-export-rows-shown"]');
      var all = q('label[for="phs-export-rows-all"]');
      shown.textContent = "Rows as shown (" + counts.shown + ")";
      if (counts.all !== undefined) all.textContent = "All rows (" + counts.all + ")";
    }

    function scheduleRender() {
      updateFields();
      // The old preview's file no longer matches the settings on screen the
      // moment any of them changes, not only once the debounce fires, so
      // Save is disabled here rather than waiting for render() to catch up.
      setSaveEnabled(false);
      setStatus("Preparing preview…");
      clearTimeout(state.timer);
      state.timer = setTimeout(render, DEBOUNCE_MS);
    }

    function open(trigger) {
      state.trigger = trigger;
      var isChart = kind() === "chart";
      q("#phs-export-dialog-title").textContent =
        "Download: " + (attr("title") || (isChart ? "chart" : "table"));
      setChecked("what", isChart ? "image" : "data");
      setChecked("image-format", "png");
      setChecked("data-format", "csv");
      setChecked("rows", "shown");
      // Plain labels, not whatever counts the last component's preview
      // left behind. updateRowCounts() fills the real counts in once
      // this component's own preview replies.
      q('label[for="phs-export-rows-shown"]').textContent = "Rows as shown";
      q('label[for="phs-export-rows-all"]').textContent = "All rows";
      q("#phs-export-size").value = "screen";
      var size = screenSize();
      q("#phs-export-width").value = size[0];
      q("#phs-export-height").value = size[1];
      q("#phs-export-annotate").checked = true;
      q("#phs-export-filename").value = (attr("stem") || "download") + "_" + dateStamp();
      q(".phs-export-location").textContent = window.showSaveFilePicker
        ? "Save opens a window where you choose the folder."
        : "The file is saved to your browser's usual download location.";
      q(".phs-export-save").textContent = window.showSaveFilePicker ? "Save as…" : "Save";
      updateFields();
      bootstrap.Modal.getOrCreateInstance(dialog()).show();
      render();
    }

    function save() {
      if (!state.blob) return;
      var settings = readSettings();
      var filename = settings.filename + "." + settings.format;
      if (window.showSaveFilePicker) {
        var accept = {};
        accept[MIME[settings.format]] = ["." + settings.format];
        window
          .showSaveFilePicker({
            suggestedName: filename,
            types: [{ description: settings.format.toUpperCase(), accept: accept }],
          })
          .then(function (handle) {
            return handle.createWritable();
          })
          .then(function (writable) {
            return writable.write(state.blob).then(function () {
              return writable.close();
            });
          })
          .then(function () {
            bootstrap.Modal.getOrCreateInstance(dialog()).hide();
          })
          .catch(function (err) {
            if (err && err.name === "AbortError") return;
            setStatus("The file could not be saved. " + (err && err.message ? err.message : ""));
          });
        return;
      }
      // The preview already holds an object URL for this blob when there
      // is one to reuse. Only a URL made here, for the anchor alone, is
      // this function's own to revoke.
      var url = state.objectUrl;
      var ownUrl = !url;
      if (ownUrl) url = URL.createObjectURL(state.blob);
      var a = document.createElement("a");
      a.href = url;
      a.download = filename;
      document.body.appendChild(a);
      a.click();
      a.remove();
      if (ownUrl) URL.revokeObjectURL(url);
      bootstrap.Modal.getOrCreateInstance(dialog()).hide();
    }

    document.addEventListener("click", function (e) {
      var trigger = e.target.closest("[data-phs-export]");
      if (trigger && dialog()) open(trigger);
    });

    document.addEventListener("DOMContentLoaded", function () {
      var d = dialog();
      if (!d) return;
      // The file name field fires "change" on blur, including the blur
      // caused by a mousedown on Save, which would disable Save before
      // its click is handled and lose that first click. Its own "input"
      // listener below already keeps the extension in step as the reader
      // types, so nothing is lost by skipping it here.
      d.querySelector(".phs-export-form").addEventListener("change", function (e) {
        if (e.target.id === "phs-export-filename") return;
        scheduleRender();
      });
      d.querySelector(".phs-export-form").addEventListener("input", function (e) {
        if (e.target.id === "phs-export-filename") {
          updateFields();
          return;
        }
        scheduleRender();
      });
      d.querySelector(".phs-export-form").addEventListener("submit", function (e) {
        e.preventDefault();
      });
      d.querySelector(".phs-export-save").addEventListener("click", save);
      // Bootstrap's focus trap is still active at hide.bs.modal and pulls
      // focus straight back to the close button, so the trigger needs
      // focusing again on hidden.bs.modal, once the trap has deactivated,
      // for it to stick.
      d.addEventListener("hide.bs.modal", function () {
        if (state.trigger) state.trigger.focus();
      });
      d.addEventListener("hidden.bs.modal", function () {
        clearTimeout(state.timer);
        state.pending = null;
        clearPreview();
        setStatus("");
        if (state.trigger) state.trigger.focus();
      });
    });

    // Guarded by window.Shiny, matching phs-router.js and
    // phs-form-validation.js, so this file evaluating before Shiny defines
    // window.Shiny cannot throw a ReferenceError.
    if (window.Shiny) {
      Shiny.addCustomMessageHandler("phs-export-ready", onReady);
    }

    // phs-disconnect.js freezes every other control on the page, but a
    // dialog already open with a ready preview sits outside that sweep,
    // so the same shiny:disconnected signal is listened for here too.
    $(document).on("shiny:disconnected", function () {
      var d = dialog();
      if (d && d.classList.contains("show")) {
        setSaveEnabled(false);
        setStatus("The connection to the app has been lost.");
      }
    });
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-export-dialog] init failed:", _phs_err);
    }
  }
})();
