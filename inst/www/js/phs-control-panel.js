// PHS Control Panel / Filter Panel — client-side interactions
//
// Responsibilities:
//   1. Date picker orientation: force date range pickers to open downward.
//   2. Inline reset confirmation: show/hide the confirm panel.
//   3. Edit filters: toggle optional filters on/off via the edit panel.
//   4. Batch mode Apply button: show/hide dynamic "Apply filters" button via custom message.
//   5. Filter announcer: update aria-live region via custom message.
//   6. Selectize "+N more" badge: compact count for overflow multi-select items.
//   7. Switch control: update active class and fire Shiny.setInputValue on radio change.
//   8. Per-filter clear button: show/hide based on active state from server.
//   9. Mobile control panel collapse: toggle inputs visibility at ≤575px.
//  10. Tree-select all-option mutual exclusion (capture phase).

$(document).on('shiny:connected', function () {

  // ============================================================================
  // 1. Date picker orientation — force calendar to open below the input field
  // ============================================================================
  // bootstrap-datepicker re-evaluates orientation on every "show" event, so a
  // once-only option set is not reliable.  We hook into "show" and immediately
  // reposition the visible picker below its input.

  // Track the currently focused date input so scroll handler can reposition.
  var $activeDateInput = null;

  function forceDatePickerDown($input) {
    // Small rAF delay so the picker DOM is fully rendered before we read offsets
    requestAnimationFrame(function () {
      var $picker = $('.datepicker-dropdown:visible');
      if ($picker.length === 0) return;

      $picker.each(function () {
        var $p = $(this);
        var rect   = $input[0].getBoundingClientRect();
        var top    = rect.bottom + window.scrollY + 4;
        $p.removeClass('datepicker-orient-top')
          .addClass('datepicker-orient-bottom')
          .css({ top: top, bottom: 'auto' });
      });
    });
  }

  // "show" fires on the individual input inside .input-daterange
  $(document).on('show', '.input-daterange input', function () {
    $activeDateInput = $(this);
    forceDatePickerDown($activeDateInput);
  });

  $(document).on('hide', '.input-daterange input', function () {
    $activeDateInput = null;
  });

  // Reposition the open picker when the page scrolls (e.g. sticky navbar changes height).
  $(window).on('scroll.phsDatePicker', function () {
    if ($activeDateInput && $('.datepicker-dropdown:visible').length > 0) {
      forceDatePickerDown($activeDateInput);
    }
  });

  // Re-check on every Shiny idle in case dynamically rendered date inputs
  // are initialised after page load
  $(document).on('shiny:idle', function () {
    requestAnimationFrame(function () {
      var $picker = $('.datepicker-dropdown:visible');
      if ($picker.length > 0) {
        var $input = $activeDateInput || $('.input-daterange input:focus').first();
        if ($input && $input.length > 0) forceDatePickerDown($input);
      }
    });
  });


  // ============================================================================
  // 2. Inline reset confirmation
  // ============================================================================

  $(document).on('click', '[data-phs-confirm-target]', function () {
    var targetId = $(this).data('phsConfirmTarget');
    var $confirmPanel = $('#' + targetId);
    if ($confirmPanel.length) {
      $(this).hide();
      $confirmPanel.removeClass('d-none');
      // Auto-focus the confirm (danger) button for keyboard accessibility
      $confirmPanel.find('.btn-danger').first().trigger('focus');
    }
  });

  $(document).on('click', '.phs-reset-cancel-btn', function () {
    var $panel = $(this).closest('.phs-reset-confirm-panel');
    var $group = $panel.closest('.phs-filter-footer-reset-group');
    $panel.addClass('d-none');
    var $resetBtn = $group.find('[data-phs-confirm-target]');
    $resetBtn.show().trigger('focus');
  });

  // "Reset filters" danger button — Shiny handles the actual reset server-side;
  // JS hides the confirm panel after a brief delay (server sends phs_filter_reset_done).
  // Focus moves to the control-panel region so screen readers pick up the
  // aria-live announcement on the panel's status element.
  $(document).on('click', '.phs-filter-footer-reset-group .btn-danger', function () {
    var $panel = $(this).closest('.phs-reset-confirm-panel');
    $panel.addClass('d-none');
  });

  // Move focus to the first focusable control inside a panel. Used after
  // actions that remove the currently-focused button (Apply, Reset, Clear).
  function focusFirstControlIn($panel) {
    if (!$panel || !$panel.length) return;
    var $first = $panel.find(
      '.phs-control-inputs button:not(.d-none), ' +
      '.phs-control-inputs [tabindex="0"], ' +
      '.phs-control-inputs input:not([type="hidden"]), ' +
      '.phs-control-inputs select, ' +
      '.phs-control-inputs textarea'
    ).filter(':visible').first();
    if ($first.length) $first.trigger('focus');
  }


  // ============================================================================
  // 3. Edit filters: toggle a filter on/off from the edit panel
  // ============================================================================
  // Each toggle button in the edit panel has:
  //   data-filter-id   = the filter's id
  //   data-shiny-input = the namespaced Shiny input ID to fire
  //   data-action      = "add" | "remove"

  $(document).on('click', '.phs-filter-edit-item', function () {
    var filterId  = $(this).data('filterId');
    var inputId   = $(this).data('shinyInput');
    var action    = $(this).data('action');
    var $panel    = $(this).closest('.phs-control-panel');

    if (!filterId || !inputId || typeof Shiny === 'undefined') return;

    Shiny.setInputValue(inputId, { id: filterId, action: action }, { priority: 'event' });

    var $wrapper = $panel.find(
      '.phs-optional-filter-wrapper[data-filter-id="' + filterId + '"]'
    );

    if (action === 'add') {
      $wrapper.removeClass('d-none');
      // Move focus to the newly-revealed filter's first focusable control
      // so keyboard users immediately land on the input they just added.
      requestAnimationFrame(function () {
        var $focusTarget = $wrapper.find(
          '.phs-tree-select-trigger, input:not([type="hidden"]), select, textarea'
        ).filter(':visible').first();
        if ($focusTarget.length) $focusTarget.trigger('focus');
      });
    } else {
      $wrapper.addClass('d-none');
    }
  });


  // ============================================================================
  // 4. Batch mode Apply button — show/hide via custom message from server
  // ============================================================================
  // msg = { btn_id: "ns-apply_filters", show: true|false }

  Shiny.addCustomMessageHandler('phs_filter_apply', function (msg) {
    var el = document.getElementById(msg.btn_id);
    if (!el) return;
    var wasHiding = !msg.show && !el.classList.contains('d-none');
    var hadFocus  = wasHiding && document.activeElement === el;
    el.classList.toggle('d-none', !msg.show);
    // If the focused Apply button just hid, move focus so keyboard users
    // don't land on <body>. The panel's aria-live region announces the
    // applied filter state, so the move is silent for screen readers.
    if (hadFocus) {
      var $panel = $(el).closest('.phs-control-panel');
      focusFirstControlIn($panel);
    }
  });

  // Toggle a filter row between Add and Remove states.
  // msg = { row_id: "ns-edit_filter_row_[id]", active: true|false }
  Shiny.addCustomMessageHandler('phs_edit_filter_state', function (msg) {
    var $row = $('#' + msg.row_id);
    if (!$row.length) return;

    var isActive = msg.active;
    $row.toggleClass('phs-edit-filter-active', isActive);
    $row.find('.phs-edit-add-btn').toggleClass('d-none', isActive);
    $row.find('.phs-edit-remove-btn').toggleClass('d-none', !isActive);

    var filterId = $row.find('.phs-filter-edit-item').first().attr('data-filter-id');
    var $panel = $row.closest('.phs-control-panel');
    $panel.find('.phs-optional-filter-wrapper[data-filter-id="' + filterId + '"]')
          .toggleClass('d-none', !isActive);
  });


  // ============================================================================
  // 5. Filter announcer — update aria-live region for screen readers
  // ============================================================================

  Shiny.addCustomMessageHandler('phs_filter_announce', function (msg) {
    var el = document.getElementById(msg.announcer_id);
    if (el) {
      el.textContent = msg.text;
    }
  });

  // Show or hide the reset button group.
  // Uses d-none (display:none) — the actions row always occupies its own flex
  // row (flex-basis:100%) so the reset button appearing never causes inputs
  // to reflow.
  // msg = { group_id: "ns-filter_reset_group", show: true|false }
  Shiny.addCustomMessageHandler('phs_filter_reset_visibility', function (msg) {
    var el = document.getElementById(msg.group_id);
    if (el) {
      el.classList.toggle('d-none', !msg.show);
    }
  });

  // Called after reset completes: hide the confirm panel and announce to screen readers.
  // msg = { group_id: "ns-filter_reset_group", announcer_id: "ns-filter_announcer" }
  Shiny.addCustomMessageHandler('phs_filter_reset_done', function (msg) {
    var $group = $('#' + msg.group_id);
    // Hide the confirm panel and restore the Reset button
    $group.find('.phs-reset-confirm-panel').addClass('d-none');
    $group.find('[data-phs-confirm-target]').show();
    // After a reset, the group itself hides (no filters are active) — focus
    // would fall to <body>. Move it to the first control so keyboard users
    // stay anchored in the panel.
    var $panel = $group.closest('.phs-control-panel');
    focusFirstControlIn($panel);
    // Announce to screen readers
    var announcer = document.getElementById(msg.announcer_id);
    if (announcer) {
      announcer.textContent = 'All filters have been reset to their defaults.';
    }
  });


  // ============================================================================
  // 6. Selectize "+N more" badge
  // ============================================================================
  // Height-locked selectize inputs show only the first tag. A "+N more" badge
  // after the first tag indicates additional selections. The dropdown
  // (closeAfterSelect = FALSE) lets users see and toggle all items.

  function updateSelectizeSummary($container) {
    var $input = $container.find('.selectize-input');
    var $items = $input.children('.item');
    if ($items.length === 0) return;

    $input.find('.phs-selectize-count').remove();
    $items.removeClass('phs-selectize-hidden');

    if ($items.length <= 1) return;

    $items.slice(1).addClass('phs-selectize-hidden');
    var extra = $items.length - 1;
    $('<span class="phs-selectize-count">+' + extra + ' more</span>')
      .insertAfter($items.first());
  }

  $(document).on('shiny:value shiny:idle', function () {
    requestAnimationFrame(function () {
      $('.phs-control-panel .selectize-control').each(function () {
        updateSelectizeSummary($(this));
      });
    });
  });

  $(document).on('change', '.phs-control-panel select', function () {
    var $ctrl = $(this).closest('.shiny-input-container').find('.selectize-control');
    if ($ctrl.length) updateSelectizeSummary($ctrl);
  });

  // Fired by onInitialize after silent removeItem calls (which suppress DOM events)
  $(document).on('phs:badge-update', '.selectize-control', function () {
    updateSelectizeSummary($(this));
  });


  // ============================================================================
  // 7. Switch control — sync active class and fire Shiny input
  // ============================================================================
  // btn-check radio inputs are not automatically bound by Shiny's input system.
  // We listen for the native "change" event on the hidden radio inputs and:
  //   a) Update the .phs-switch-active class on the corresponding label
  //   b) Fire Shiny.setInputValue(switchId, value) so the server reactive updates

  $(document).on('change', 'input.btn-check[data-phs-switch-input]', function () {
    var $radio    = $(this);
    var switchId  = $radio.data('phsSwitchInput');
    var value     = $radio.val();
    var $group    = $radio.closest('.phs-switch-group');

    if (!switchId || typeof Shiny === 'undefined') return;

    // Update active class on all labels in this group
    $group.find('.phs-switch-option').removeClass('phs-switch-active');
    var $label = $group.find('label[for="' + $radio.attr('id') + '"]');
    $label.addClass('phs-switch-active');

    // Notify Shiny
    Shiny.setInputValue(switchId, value, { priority: 'event' });

    // Announce the new switch selection via the panel's aria-live region.
    // Native radio change is announced by most screen readers, but the group's
    // accessible name + value isn't always read together — this makes the
    // change unambiguous (e.g. "View by: Rates").
    var $panel    = $group.closest('.phs-control-panel');
    var $announcer = $panel.find('[id$="filter_announcer"]').first();
    if ($announcer.length) {
      var groupLabel = ($group.attr('aria-label') || '').trim();
      var optLabel   = $label.text().trim();
      $announcer.text(groupLabel ? groupLabel + ': ' + optLabel : optLabel);
    }
  });

  // Initialise active class on page load (the checked radio's label)
  function initSwitchActiveState() {
    $('input.btn-check[data-phs-switch-input]:checked').each(function () {
      var $radio = $(this);
      var $group = $radio.closest('.phs-switch-group');
      $group.find('.phs-switch-option').removeClass('phs-switch-active');
      $group.find('label[for="' + $radio.attr('id') + '"]').addClass('phs-switch-active');
    });
  }

  initSwitchActiveState();
  $(document).on('shiny:idle', initSwitchActiveState);

  // ============================================================================
  // 8. Per-filter clear button: show/hide based on active state from server,
  //    and fire a Shiny input when clicked so the server can reset the filter.
  // ============================================================================

  // Server sends { btn_filter_id: "<ns(filter_id)>", active: true|false }
  Shiny.addCustomMessageHandler('phs_filter_single_active', function (msg) {
    var $clearBtn = $('[data-filter-id="' + msg.btn_filter_id + '"].phs-filter-clear-btn');
    if ($clearBtn.length === 0) return;

    if (msg.active) {
      $clearBtn.removeClass('d-none');
    } else {
      $clearBtn.addClass('d-none');
    }

    // Update the active-filter count badge on the toggle button for this panel.
    // Count visible clear buttons (one per active filter) within the panel.
    var $panel      = $clearBtn.closest('.phs-control-panel');
    var activeCount = $panel.find('.phs-filter-clear-btn:not(.d-none)').length;
    var $badge      = $panel.find('.phs-toggle-count').first();
    if ($badge.length) {
      if (activeCount > 0) {
        $badge.text(activeCount).removeClass('d-none');
      } else {
        $badge.text('').addClass('d-none');
      }
    }
  });

  // When the user clicks a clear button, fire a Shiny input with the bare filter ID.
  // The server observeEvent('clear_filter', ...) picks it up and calls reset_single_filter.
  // After clearing, the clear button hides — move focus to the adjacent input
  // so keyboard users can keep working without landing on <body>.
  $(document).on('click', '.phs-filter-clear-btn', function () {
    var $btn       = $(this);
    var shinyInput = $btn.data('shinyInput');
    var filterName = $btn.data('filterName');
    if (!shinyInput || !filterName || typeof Shiny === 'undefined') return;
    var $wrapper = $btn.closest('.phs-filter-item-wrapper');
    Shiny.setInputValue(shinyInput, filterName, { priority: 'event' });
    // Defer focus — the server round-trip hides the button before we move.
    requestAnimationFrame(function () {
      var $focusTarget = $wrapper.find(
        '.phs-tree-select-trigger, input:not([type="hidden"]), select, textarea'
      ).filter(':visible').first();
      if ($focusTarget.length) $focusTarget.trigger('focus');
    });
  });

  // ============================================================================
  // 9. Mobile control panel collapse
  // ============================================================================
  // The toggle button lives in .phs-page-heading-row alongside the page H1
  // (outside .phs-control-panel), so CSS @container cannot control its
  // visibility.  JS is the SOLE mechanism: a ResizeObserver on each
  // .phs-control-panel measures the panel's own rendered width (not the
  // viewport) and adds/removes .phs-toggle-visible on the toggle button at the
  // same 767px threshold as the @container rules that switch the inputs layout.
  // The .phs-toggle-count badge is kept in sync by the section 8 handler.

  var CTRL_MOBILE_BP = 767;

  function applyCollapseForWidth($btn, $body, width) {
    if (width <= CTRL_MOBILE_BP) {
      // First time we enter the narrow range: collapse and record init.
      // Subsequent width changes within the narrow range keep user's state.
      if (!$body.data('phs-collapse-init')) {
        $body.addClass('phs-inputs-collapsed');
        $btn.attr('aria-expanded', 'false');
        $body.data('phs-collapse-init', true);
      }
      // Toggle button lives in the heading row (outside the panel container),
      // so CSS @container cannot show it.  JS adds/removes phs-toggle-visible.
      $btn.addClass('phs-toggle-visible');
    } else {
      // Wide panel: body always visible; clear init so next narrow visit
      // starts collapsed again.
      $body.removeClass('phs-inputs-collapsed');
      $btn.attr('aria-expanded', 'true');
      $body.removeData('phs-collapse-init');
      $btn.removeClass('phs-toggle-visible');
    }
  }

  // Attach a ResizeObserver to each panel that has a collapse toggle.
  // The toggle button now lives in the heading row (outside .phs-control-panel),
  // so we locate the panel via the body element it controls, not via btn.closest().
  // ResizeObserver fires once immediately on observe() with the current size,
  // so no separate initial measurement is needed.
  $('[data-phs-collapse-target]').each(function () {
    var $btn   = $(this);
    var bodyId = $btn.data('phsCollapseTarget');
    var $body  = $('#' + bodyId);
    if (!$body.length) return;

    // Locate the panel from the body (reliable whether toggle is inside or outside it).
    var $panel = $body.closest('.phs-control-panel');
    if (!$panel.length) return;

    var panel = $panel[0];

    if (typeof ResizeObserver !== 'undefined') {
      var ro = new ResizeObserver(function (entries) {
        var width = entries[0].contentRect.width;
        applyCollapseForWidth($btn, $body, width);
      });
      ro.observe(panel);
    } else {
      // Fallback for browsers without ResizeObserver: use window resize with
      // panel's bounding rect (less accurate but functionally equivalent).
      applyCollapseForWidth($btn, $body, panel.getBoundingClientRect().width);
      var fallbackTimer;
      $(window).on('resize.phsCollapse', function () {
        clearTimeout(fallbackTimer);
        fallbackTimer = setTimeout(function () {
          applyCollapseForWidth($btn, $body, panel.getBoundingClientRect().width);
        }, 150);
      });
    }
  });

  $(document).on('click', '[data-phs-collapse-target]', function () {
    var $btn      = $(this);
    var bodyId    = $btn.data('phsCollapseTarget');
    var $body     = $('#' + bodyId);
    var collapsed = $body.hasClass('phs-inputs-collapsed');

    if (collapsed) {
      $body.removeClass('phs-inputs-collapsed');
      $btn.attr('aria-expanded', 'true');
    } else {
      $body.addClass('phs-inputs-collapsed');
      $btn.attr('aria-expanded', 'false');
    }
  });


  // ============================================================================
  // 10. Tree-select all-option mutual exclusion (capture phase)
  // ============================================================================
  // Runs before phs-select-input.js notifyShiny so the corrected checkbox
  // state is what Shiny receives.
  // data-has-all-option marks filter selects that have a sentinel "All" value.
  // data-all-sentinel holds the sentinel string (__phs_all__).
  // Capture phase (addEventListener third arg = true) ensures we run before
  // jQuery bubble-phase handlers on the container.

  document.addEventListener('change', function (e) {
    var cb = e.target;
    if (!cb.classList || !cb.classList.contains('phs-tree-checkbox')) return;

    var container = cb.closest('.phs-tree-select[data-has-all-option]');
    if (!container) return;

    var sentinel = container.getAttribute('data-all-sentinel');
    if (!sentinel) return;

    if (cb.checked && cb.value === sentinel) {
      // "All" just checked — uncheck every other leaf checkbox
      var leafCbs = container.querySelectorAll('.phs-tree-leaf .phs-tree-checkbox');
      for (var i = 0; i < leafCbs.length; i++) {
        if (leafCbs[i] !== cb) leafCbs[i].checked = false;
      }
    } else if (cb.checked && cb.value !== sentinel) {
      // Non-sentinel checked — uncheck the sentinel leaf
      var sentinelCb = container.querySelector(
        '.phs-tree-leaf .phs-tree-checkbox[value="' + sentinel + '"]'
      );
      if (sentinelCb) sentinelCb.checked = false;
    }
  }, true);

});
