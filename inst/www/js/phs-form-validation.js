/**
 * PHS Form Validation — Client-side progressive enhancement
 *
 * Provides immediate validation feedback while the server remains authoritative.
 * Works with the form system's materialise output:
 *   - Fields wrapped in .phs-form-field
 *   - Error container .phs-form-field-error with [id] for aria-describedby
 *   - Error summary .phs-form-error-summary[role="alert"]
 *   - data-rules JSON attribute on .phs-form-field for client-checkable rules
 *
 * Server communication:
 *   - Listens for 'phs-form-field-errors' custom message to display server errors
 *   - Listens for 'phs-form-clear-errors' to reset error state
 *   - Listens for 'phs-form-error-summary' to update the summary panel
 */

(function () {
  "use strict";

  try {
    // ============================================================================
    // Field error display
    // ============================================================================

    /**
     * Show an error on a specific field.
     * @param {string} fieldId - The input element ID (namespaced).
     * @param {string} message - Error message to display.
     */
    function showFieldError(fieldId, message) {
      var wrapper = document.getElementById(fieldId + "-field");
      if (!wrapper) return;

      wrapper.classList.add("phs-form-field--error");

      var errorEl = document.getElementById(fieldId + "-error");
      if (errorEl) {
        errorEl.textContent = message;
      }

      // Set aria-invalid on the input (or the trigger for select inputs)
      var input = wrapper.querySelector(
        "input:not([type='hidden']):not(.phs-tree-select-search), textarea, .phs-tree-select-trigger",
      );
      if (input) {
        input.setAttribute("aria-invalid", "true");
      }
    }

    /**
     * Clear error on a specific field.
     * @param {string} fieldId - The input element ID (namespaced).
     */
    function clearFieldError(fieldId) {
      var wrapper = document.getElementById(fieldId + "-field");
      if (!wrapper) return;

      wrapper.classList.remove("phs-form-field--error");

      var errorEl = document.getElementById(fieldId + "-error");
      if (errorEl) {
        errorEl.textContent = "";
      }

      var input = wrapper.querySelector(
        "input, select, textarea, .phs-tree-select",
      );
      if (input) {
        input.removeAttribute("aria-invalid");
      }
    }

    // ============================================================================
    // Error summary (built with safe DOM methods — no innerHTML)
    // ============================================================================

    /**
     * Build error summary DOM from a list of error objects.
     * @param {string} formId - The form element ID.
     * @param {Array} errors - Array of {fieldId, label, message} objects, or
     *                         empty/null to clear.
     */
    function updateErrorSummary(formId, errors) {
      var summary = document.getElementById(formId + "-error-summary");
      if (!summary) return;

      // Clear existing content safely
      while (summary.firstChild) {
        summary.removeChild(summary.firstChild);
      }

      if (!errors || !errors.length) {
        summary.style.display = "none";
        return;
      }

      // Build title
      var title = document.createElement("p");
      title.className = "phs-form-error-summary-title";
      title.textContent =
        "There " +
        (errors.length === 1
          ? "is 1 error"
          : "are " + errors.length + " errors") +
        " in this form";
      summary.appendChild(title);

      // Build error list
      var ul = document.createElement("ul");
      ul.className = "phs-form-error-summary-list";

      errors.forEach(function (err) {
        var li = document.createElement("li");
        var a = document.createElement("a");
        a.href = "#" + err.fieldId;
        a.textContent = (err.label || err.fieldId) + ": " + err.message;
        a.addEventListener("click", function (e) {
          e.preventDefault();
          var target = document.getElementById(err.fieldId);
          if (target) {
            target.focus();
            target.scrollIntoView({ behavior: "smooth", block: "center" });
          }
        });
        li.appendChild(a);
        ul.appendChild(li);
      });

      summary.appendChild(ul);
      summary.style.display = "";

      // Move focus to summary for screen reader announcement
      summary.setAttribute("tabindex", "-1");
      summary.focus();
    }

    // ============================================================================
    // Client-side validation (progressive enhancement)
    // ============================================================================

    /**
     * Validate a field value against client-checkable rules.
     * Returns null if valid, or the first error message string.
     *
     * @param {*} value - The field value.
     * @param {Array} rules - Array of rule objects from data-rules attribute.
     * @returns {string|null}
     */
    function validateField(value, rules) {
      if (!rules || !rules.length) return null;

      for (var i = 0; i < rules.length; i++) {
        var rule = rules[i];
        var error = checkRule(value, rule);
        if (error) return error;
      }

      return null;
    }

    /**
     * Check a single rule against a value.
     * Only handles rules that can be checked client-side.
     *
     * @param {*} value
     * @param {Object} rule
     * @returns {string|null}
     */
    function checkRule(value, rule) {
      var isEmpty = value === null || value === undefined || value === "";

      switch (rule.type) {
        case "required":
          if (isEmpty) return rule.message || "This field is required";
          break;

        case "max_length":
          if (!isEmpty && String(value).length > rule.value) {
            return (
              rule.message || "Must be at most " + rule.value + " characters"
            );
          }
          break;

        case "min_length":
          if (!isEmpty && String(value).length < rule.value) {
            return (
              rule.message || "Must be at least " + rule.value + " characters"
            );
          }
          break;

        case "pattern":
          if (!isEmpty && !new RegExp(rule.value).test(String(value))) {
            return rule.message || "Invalid format";
          }
          break;

        case "email":
          if (!isEmpty && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(String(value))) {
            return rule.message || "Must be a valid email address";
          }
          break;

        case "url":
          if (!isEmpty && !/^https?:\/\//.test(String(value))) {
            return rule.message || "Must be a valid URL";
          }
          break;

        case "min_value":
          if (!isEmpty && Number(value) < rule.value) {
            return rule.message || "Must be at least " + rule.value;
          }
          break;

        case "max_value":
          if (!isEmpty && Number(value) > rule.value) {
            return rule.message || "Must be at most " + rule.value;
          }
          break;

        // 'custom' and 'when' rules are server-only — skip client-side
      }

      return null;
    }

    // ============================================================================
    // Debounced field validation on blur
    // ============================================================================

    /**
     * Attach blur validation to form fields with data-rules.
     * @param {HTMLElement} form - The form element.
     */
    function attachBlurValidation(form) {
      var fields = form.querySelectorAll(".phs-form-field[data-rules]");

      fields.forEach(function (wrapper) {
        var rulesJson = wrapper.getAttribute("data-rules");
        var rules;
        try {
          rules = JSON.parse(rulesJson);
        } catch (e) {
          return;
        }

        // Skip hidden elements — Selectize hides the native <select> and our
        // blur handler would fire on the invisible element with an empty value,
        // incorrectly triggering "required" errors.
        var input = wrapper.querySelector(
          "input:not([type='hidden']), select, textarea",
        );
        if (!input || getComputedStyle(input).display === "none") return;

        input.addEventListener("blur", function () {
          var value = input.value;
          var error = validateField(value, rules);
          var fieldId = input.id;

          if (error) {
            showFieldError(fieldId, error);
          } else {
            clearFieldError(fieldId);
          }
        });

        // Clear error on input (immediate feedback)
        input.addEventListener("input", function () {
          if (wrapper.classList.contains("phs-form-field--error")) {
            var value = input.value;
            var error = validateField(value, rules);
            if (!error) {
              clearFieldError(input.id);
            }
          }
        });
      });
    }

    // ============================================================================
    // Multi-step form navigation
    // ============================================================================

    /**
     * Show a specific step in a multi-step form.
     * Updates panel visibility, indicator state, and button visibility.
     * @param {HTMLElement} form - The form element.
     * @param {number} stepIndex - Zero-based step index.
     * @param {number} [maxVisited] - Zero-based index of the furthest step ever
     *   reached. Defaults to stepIndex. Steps up to maxVisited are marked as
     *   completed and clickable, allowing forward navigation after going back.
     */
    function showStep(form, stepIndex, maxVisited) {
      if (maxVisited === undefined) maxVisited = stepIndex;
      var panels = form.querySelectorAll(".phs-form-step-panel");
      var indicators = form.querySelectorAll(".phs-form-step-item");
      var totalSteps = panels.length;
      var isFirst = stepIndex === 0;
      var isLast = stepIndex === totalSteps - 1;

      // Toggle panel visibility
      panels.forEach(function (panel, i) {
        panel.classList.toggle("phs-form-step-panel--active", i === stepIndex);
      });

      // Update step indicator states + aria.
      // A step is "completed" (clickable) if it has been visited before, even if
      // the user has since navigated back to an earlier step.
      indicators.forEach(function (item, i) {
        item.classList.remove(
          "phs-form-step-item--active",
          "phs-form-step-item--completed",
        );
        item.removeAttribute("aria-current");

        if (i === stepIndex) {
          item.classList.add("phs-form-step-item--active");
          item.setAttribute("aria-current", "step");
        } else if (i <= maxVisited) {
          item.classList.add("phs-form-step-item--completed");
        }
      });

      // Toggle Previous button
      var prevBtn = form.querySelector(".phs-form-step-prev");
      if (prevBtn) {
        prevBtn.style.display = isFirst ? "none" : "";
      }

      // Toggle Next vs Submit
      var nextBtn = form.querySelector(".phs-form-step-next");
      var submitBtn = form.querySelector(".phs-form-btn-submit");
      if (nextBtn) {
        nextBtn.style.display = isLast ? "none" : "";
      }
      if (submitBtn) {
        submitBtn.style.display = isLast ? "" : "none";
      }

      // Scroll to top of form
      form.scrollIntoView({ behavior: "smooth", block: "start" });
    }

    /**
     * Attach click handlers to step indicator items for direct navigation.
     * Only allows navigation to completed (past) steps, not future ones.
     * @param {HTMLElement} form - The form element.
     */
    function attachStepIndicatorClicks(form) {
      var items = form.querySelectorAll(".phs-form-step-item");
      if (!items.length) return;

      items.forEach(function (item) {
        item.addEventListener("click", function () {
          var targetStep = parseInt(item.getAttribute("data-step"), 10);
          // Only allow clicking completed or active steps (not future)
          if (
            item.classList.contains("phs-form-step-item--completed") ||
            item.classList.contains("phs-form-step-item--active")
          ) {
            // Send step change request to Shiny server
            var ol = item.closest(".phs-form-steps");
            var formId = ol ? ol.getAttribute("data-form-id") : null;
            if (formId && window.Shiny) {
              Shiny.setInputValue(
                formId.replace(/-form$/, "-step_goto"),
                targetStep,
                { priority: "event" },
              );
            }
          }
        });

        // Keyboard support (Enter/Space)
        item.addEventListener("keydown", function (e) {
          if (e.key === "Enter" || e.key === " ") {
            e.preventDefault();
            item.click();
          }
        });
      });
    }

    // ============================================================================
    // Shiny message handlers
    // ============================================================================

    if (window.Shiny) {
      // Server sends field-level errors
      Shiny.addCustomMessageHandler("phs-form-field-errors", function (msg) {
        // msg: { errors: { fieldId: message, ... }, formId: "..." }
        if (msg.errors) {
          Object.keys(msg.errors).forEach(function (fieldId) {
            if (msg.errors[fieldId]) {
              showFieldError(fieldId, msg.errors[fieldId]);
            } else {
              clearFieldError(fieldId);
            }
          });
        }
      });

      // Server clears all field errors for a form
      Shiny.addCustomMessageHandler("phs-form-clear-errors", function (msg) {
        // msg: { formId: "..." }
        var form = document.getElementById(msg.formId);
        if (!form) return;

        var errorFields = form.querySelectorAll(".phs-form-field--error");
        errorFields.forEach(function (wrapper) {
          var input = wrapper.querySelector("input, select, textarea");
          if (input) {
            clearFieldError(input.id);
          }
        });

        updateErrorSummary(msg.formId, null);
      });

      // Server sends error summary as structured data
      Shiny.addCustomMessageHandler("phs-form-error-summary", function (msg) {
        // msg: { formId: "...", errors: [{fieldId, label, message}, ...] }
        updateErrorSummary(msg.formId, msg.errors);
      });

      // Server requests scroll to error summary after validation failure
      Shiny.addCustomMessageHandler(
        "phs-form-scroll-to-errors",
        function (msg) {
          // msg: { formId: "..." }
          // Use requestAnimationFrame to wait for renderUI to update the DOM
          requestAnimationFrame(function () {
            var form = document.getElementById(msg.formId);
            if (!form) return;
            var summary = form.querySelector(".phs-form-error-summary");
            if (summary) {
              summary.scrollIntoView({ behavior: "smooth", block: "start" });
              summary.setAttribute("tabindex", "-1");
              summary.focus();
            }
          });
        },
      );

      // Server triggers step change in multi-step form
      Shiny.addCustomMessageHandler("phs-form-show-step", function (msg) {
        // msg: { formId: "...", step: 0, maxVisited: 2 }
        var form = document.getElementById(msg.formId);
        if (form) {
          showStep(form, msg.step, msg.maxVisited);
        }
      });

      // Disable submit button and add spinner (fired immediately on submit click,
      // before the server responds — prevents double-submission)
      Shiny.addCustomMessageHandler("phs-form-set-submitting", function (msg) {
        var form = document.getElementById(msg.formId);
        if (!form) return;
        form.classList.add("phs-form--submitting");
        var btn = form.querySelector(".phs-form-btn-submit");
        if (btn) {
          btn.disabled = true;
          btn.setAttribute("aria-busy", "true");
        }
      });

      // Re-enable submit button (called on submission error)
      Shiny.addCustomMessageHandler(
        "phs-form-clear-submitting",
        function (msg) {
          var form = document.getElementById(msg.formId);
          if (!form) return;
          form.classList.remove("phs-form--submitting");
          var btn = form.querySelector(".phs-form-btn-submit");
          if (btn) {
            btn.disabled = false;
            btn.removeAttribute("aria-busy");
          }
        },
      );

      // Hide form, show success wrapper; focus success heading for screen readers
      Shiny.addCustomMessageHandler("phs-form-show-success", function (msg) {
        var form = document.getElementById(msg.formId);
        if (!form) return;
        form.classList.remove("phs-form--submitting");
        form.style.display = "none";
        var container = form.closest(".phs-form-container");
        if (!container) return;
        var wrapper = container.querySelector(".phs-form-success-wrapper");
        if (wrapper) {
          wrapper.style.display = "";
          // Focus the success heading once Shiny renders the uiOutput content
          requestAnimationFrame(function () {
            var heading = wrapper.querySelector("[tabindex='-1']");
            if (heading) heading.focus();
          });
        }
      });

      // Show form in review mode: submit button hidden, review banner visible
      Shiny.addCustomMessageHandler("phs-form-show-review", function (msg) {
        var form = document.getElementById(msg.formId);
        if (!form) return;
        var container = form.closest(".phs-form-container");
        if (container) {
          var wrapper = container.querySelector(".phs-form-success-wrapper");
          if (wrapper) wrapper.style.display = "none";
        }
        form.style.display = "";
        form.classList.add("phs-form--review");
        // Focus the review banner heading so screen readers announce the state
        requestAnimationFrame(function () {
          var banner = form.querySelector(".phs-form-review-banner");
          if (banner) {
            banner.setAttribute("tabindex", "-1");
            banner.focus();
          }
        });
      });

      // Show form in normal (editable) mode; clear review state and re-enable submit
      Shiny.addCustomMessageHandler("phs-form-show-form", function (msg) {
        var form = document.getElementById(msg.formId);
        if (!form) return;
        var container = form.closest(".phs-form-container");
        if (container) {
          var wrapper = container.querySelector(".phs-form-success-wrapper");
          if (wrapper) wrapper.style.display = "none";
        }
        form.style.display = "";
        form.classList.remove("phs-form--review");
        form.classList.remove("phs-form--submitting");
        // Re-enable submit button in case it was left disabled by a prior submission
        var btn = form.querySelector(".phs-form-btn-submit");
        if (btn) {
          btn.disabled = false;
          btn.removeAttribute("aria-busy");
        }
      });
    }

    // ============================================================================
    // Character counter for textarea inputs
    // ============================================================================

    /**
     * Update a character counter element to reflect current input length.
     * @param {HTMLElement} counter - The .phs-form-char-count element.
     * @param {number} length - Current character count.
     */
    function updateCharCount(counter, length) {
      var max = parseInt(counter.getAttribute("data-max"), 10);
      counter.textContent = length + " / " + max;

      if (length > max) {
        counter.classList.add("phs-form-char-count--over");
      } else {
        counter.classList.remove("phs-form-char-count--over");
      }
    }

    /**
     * Attach character counter listeners to all textareas with .phs-form-char-count.
     * @param {HTMLElement} form - The form element.
     */
    function attachCharCounters(form) {
      var counters = form.querySelectorAll(".phs-form-char-count");

      counters.forEach(function (counter) {
        var inputId = counter.getAttribute("data-input");
        var textarea = document.getElementById(inputId);
        if (!textarea) return;

        // Set initial count from current value
        updateCharCount(counter, textarea.value.length);

        // Update on every keystroke / paste
        textarea.addEventListener("input", function () {
          updateCharCount(counter, textarea.value.length);
        });
      });
    }

    // ============================================================================
    // Error clearing on change (for all field types, with or without rules)
    // ============================================================================

    /**
     * For every form field, clear server-set errors when the user interacts.
     * This covers cases where data-rules is absent or server-only, so
     * attachBlurValidation hasn't attached a listener.
     * @param {HTMLElement} form - The form element.
     */
    function attachChangeClearing(form) {
      // Checkboxes and radios: clear server-set errors on change
      $(form).on(
        "change",
        ".phs-form-field input[type='checkbox'], .phs-form-field input[type='radio']",
        function () {
          var wrapper = this.closest(".phs-form-field");
          if (wrapper && wrapper.classList.contains("phs-form-field--error")) {
            clearFieldError(this.id);
          }
        },
      );

      // Select inputs (phs-tree-select): the Shiny binding fires a 'change'
      // event on the container when the user changes their selection
      $(form).on("change", ".phs-form-field .phs-tree-select", function () {
        var wrapper = this.closest(".phs-form-field");
        if (wrapper && wrapper.classList.contains("phs-form-field--error")) {
          var inputId = this.getAttribute("data-input-id");
          if (inputId) clearFieldError(inputId);
        }
      });
    }

    // ============================================================================
    // Initialisation
    // ============================================================================

    /**
     * Initialise form validation for all .phs-form elements on the page.
     */
    function initFormValidation() {
      var forms = document.querySelectorAll(".phs-form");
      forms.forEach(function (form) {
        attachBlurValidation(form);
        attachChangeClearing(form);
        attachCharCounters(form);
        attachStepIndicatorClicks(form);
      });
    }

    // Run on DOMContentLoaded
    if (document.readyState === "loading") {
      document.addEventListener("DOMContentLoaded", initFormValidation);
    } else {
      initFormValidation();
    }

    // Re-initialise when Shiny reconnects or new content is added
    if (window.Shiny) {
      $(document).on("shiny:connected", function () {
        setTimeout(initFormValidation, 100);
      });
    }

    // Error summary links move focus to the field they name. Delegated so
    // summaries rendered after validation are covered without rebinding.
    document.addEventListener("click", function (e) {
      var link = e.target.closest(".phs-form-error-summary a[href^='#']");
      if (!link) return;
      e.preventDefault();
      var el = document.getElementById(link.getAttribute("href").slice(1));
      if (!el) return;
      el.focus();
      el.scrollIntoView({ behavior: "smooth", block: "center" });
    });

    // Export for external use
    window.phsFormValidation = {
      showFieldError: showFieldError,
      clearFieldError: clearFieldError,
      updateErrorSummary: updateErrorSummary,
      showStep: showStep,
      validateField: validateField,
      updateCharCount: updateCharCount,
    };
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-form-validation] init failed:", _phs_err);
    }
  }
})();
