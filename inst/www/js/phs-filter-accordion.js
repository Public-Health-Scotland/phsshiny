// PHS Filter Panel — Bootstrap 5 collapse behaviour
//
// The filter panel uses Bootstrap 5 Collapse (data-bs-toggle="collapse") on a
// button in the page header row. This file provides:
// - Summary bar show/hide on collapse events
// - Collapse open panel when switching navbar tabs
// - Select All / Deselect All for multi-select filters (selectize API)

$(document).on('shiny:connected', function() {

  // ===========================================================================
  // Summary bar: show when panel is collapsed, hide when expanded
  // ===========================================================================

  $(document).on('show.bs.collapse', '.phs-filter-panel-collapse', function() {
    // Panel is opening — hide the summary bar
    var panelId = $(this).attr('id');
    $('[data-bs-target="#' + panelId + '"]').closest('.phs-page-header-row')
      .siblings('.phs-filter-summary-bar')
      .addClass('phs-filter-summary-bar--hidden');
  });

  $(document).on('hidden.bs.collapse', '.phs-filter-panel-collapse', function() {
    // Panel has finished closing — show the summary bar
    var panelId = $(this).attr('id');
    $('[data-bs-target="#' + panelId + '"]').closest('.phs-page-header-row')
      .siblings('.phs-filter-summary-bar')
      .removeClass('phs-filter-summary-bar--hidden');
  });

  // ===========================================================================
  // Collapse open filter panels when switching navbar tabs
  // ===========================================================================

  $(document).on('shown.bs.tab', function() {
    $('.phs-filter-panel-collapse.show').each(function() {
      var bsCollapse = bootstrap.Collapse.getInstance(this);
      if (bsCollapse) bsCollapse.hide();
    });
  });

});
