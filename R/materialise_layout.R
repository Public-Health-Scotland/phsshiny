# materialise_layout.R - structural arrangement materialise methods
#
# Layout descriptors don't render their own widgets - they iterate child
# descriptors (via materialise()) and arrange the results using bslib
# layout primitives or PHS structural classes.
#
# Methods in this file:
#   materialise.phs_section         flow / columns / grid arrangement of children
#   materialise.phs_page            binds page-wide context, materialises
#                                   controls + children, glues into a tab pane
#   materialise.phs_topic           wraps phs_page children for navbar dropdown
#   materialise.phs_control_panel   container for filter and switch descriptors;
#                                   owns the panel-server lifecycle. Batch-mode
#                                   reactive plumbing lives in utils_filter_batch.R.

# ==============================================================================
# phs_section -> heading + layout container
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_section <- function(x, ns = shiny::NS(NULL),
                                    context = list(), ...) {
  # Materialise all children
  children_results <- lapply(seq_along(x$children), function(i) {
    child_context <- utils::modifyList(context, list(
      section_index = context$section_index %||% 1L,
      item_index = i
    ))
    materialise(x$children[[i]], ns = ns, context = child_context)
  })

  child_uis <- lapply(children_results, function(r) r$ui)

  # Apply layout
  section_content <- switch(
    x$layout,
    "columns" = {
      # Use Bootstrap's native grid system for reliable responsive behavior
      # Determine Bootstrap column classes based on desired column count
      col_classes <- if (x$columns == 4) {
        # 4->2->1 responsive: lg=3 cols (12/4), md=2 cols (12/6), sm=1 col (12/12)
        "col-12 col-md-6 col-lg-3"
      } else if (x$columns == 3) {
        # 3->2->1 responsive: lg=3 cols (12/4), md=2 cols (12/6), sm=1 col (12/12)
        "col-12 col-md-6 col-lg-4"
      } else if (x$columns == 2) {
        # 2->1 responsive: md=2 cols (12/6), sm=1 col (12/12)
        "col-12 col-md-6"
      } else {
        # Single column
        "col-12"
      }

      # Wrap each child in a Bootstrap grid column
      wrapped_children <- lapply(child_uis, function(child) {
        htmltools::tags$div(class = col_classes, child)
      })

      # Return Bootstrap row container
      htmltools::tags$div(
        class = "row g-3", # g-3 = gap of 1rem (16px) between columns
        !!!wrapped_children
      )
    },
    "grid" = {
      col_width <- paste0(
        round(100 / x$columns, 2), "%"
      )
      do.call(
        bslib::layout_column_wrap,
        c(list(width = col_width), child_uis)
      )
    },
    # "flow" (default): vertical stack
    htmltools::tagList(!!!child_uis)
  )

  # Description
  description_ui <- if (!is.null(x$description)) {
    htmltools::tags$p(class = "phs-section-description", x$description)
  } else {
    NULL
  }

  # KPI-only sections get warm strip background
  all_kpis <- all(vapply(x$children, function(child) {
    inherits(child, "phs_kpi")
  }, logical(1))) && length(x$children) > 0

  if (all_kpis) {
    section_content <- htmltools::tags$div(
      class = "phs-kpi-strip", section_content
    )
  }

  ui <- htmltools::tags$section(
    class = "phs-section",
    htmltools::tags$h2(class = "phs-section-heading", x$title),
    description_ui,
    htmltools::tags$hr(class = "phs-section-separator", `aria-hidden` = "true"),
    section_content
  )

  # Compose child server functions
  combined_server <- compose_servers(children_results)

  list(ui = ui, server = combined_server)
}


# ==============================================================================
# phs_page -> bslib::nav_panel
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_page <- function(x, ns = shiny::NS(NULL),
                                 context = list(), ...) {
  page_id <- x$id %||% generate_nav_id(
    x$title, parent = context$parent_id
  )
  page_ns <- shiny::NS(page_id)

  # -- Resolve the effective control panel descriptor --------------------------
  # `x$controls` may be:
  #   NULL     -> smart default: render an implicit panel iff the app declares
  #              global_controls, so global filters always have UI to manage.
  #   FALSE    -> opt out: never render a panel on this page. Warn if global
  #              filters exist, because hidden filters still mutate the data
  #              consumed by components on this page.
  #   phs_control_panel(...) -> use as-is.
  globals_declared <- !is.null(context$global_controls) &&
    length(context$global_controls) > 0

  effective_controls <- if (inherits(x$controls, "phs_control_panel")) {
    x$controls
  } else if (isFALSE(x$controls)) {
    if (globals_declared && page_has_filtered_components(x)) {
      warning(
        sprintf(
          paste0(
            "Page \"%s\" contains data that is being changed by a global ",
            "filter but the control panel is deactivated \u2014 users will ",
            "not be able to see or edit it."
          ),
          x$title
        ),
        call. = FALSE
      )
    }
    NULL
  } else if (is.null(x$controls) && globals_declared) {
    phs_control_panel()  # implicit panel; globals injected below
  } else {
    NULL
  }

  # Materialise control panel if we resolved one
  filter_panel_result <- NULL
  if (!is.null(effective_controls)) {
    # Build panel context: optionally inject global filter descriptors
    panel_context <- c(context, list(
      component_type = "filter_panel",
      page_id        = page_id
    ))
    # Inject global items when panel opts in (global_controls = TRUE, default)
    # and the app has defined global controls
    if (!isFALSE(effective_controls$global_controls) && globals_declared) {
      panel_context$global_items <- context$global_controls
    }
    filter_panel_result <- materialise(
      effective_controls,
      ns      = page_ns,
      context = panel_context
    )
  }

  # Collect page-level filter descriptors for passing to components
  # (global filter descriptors are passed separately via session$userData)
  filter_descriptors <- if (!is.null(effective_controls)) {
    effective_controls$items
  } else {
    list()
  }

  # Materialise all children
  children_results <- lapply(seq_along(x$children), function(i) {
    child_context <- list(
      page_index = context$page_index %||% 1L,
      section_index = i,
      item_index = 1L,
      config = context$config,
      has_about_data_page = context$has_about_data_page,
      has_filters = !is.null(effective_controls),
      page_id = page_id,  # Pass page_id for filter application
      filter_descriptors = filter_descriptors  # Pass for component captions
    )
    materialise(x$children[[i]], ns = page_ns, context = child_context)
  })

  child_uis <- lapply(children_results, function(r) r$ui)

  # Build the nav_panel
  icon_el <- if (!is.null(x$icon)) {
    bsicons::bs_icon(x$icon)
  } else {
    NULL
  }

  # Create page heading (H1)
  # NULL = use title, FALSE = suppress, character = use that text
  heading_text <- if (!isFALSE(x$heading)) {
    if (!is.null(x$heading)) x$heading else x$title
  } else {
    NULL
  }

  # Build page content: H1 heading + optional filter bar + sections.
  # When the filter panel has a collapsible toggle, the toggle button is placed
  # in a flex row alongside the H1 (phs-page-heading-row) so it sits at the
  # right end of the heading line rather than below it.  The toggle button is
  # hidden by CSS on desktop and revealed by the JS ResizeObserver when the
  # panel width is narrow.  filter_panel_result$toggle is NULL for non-
  # collapsible panels (single-item), in which case the H1 renders standalone.
  heading_ui <- if (!is.null(heading_text)) {
    toggle_for_heading <- if (!is.null(filter_panel_result)) filter_panel_result$toggle else NULL
    if (!is.null(toggle_for_heading)) {
      htmltools::tags$div(
        class = "phs-page-heading-row",
        htmltools::tags$h1(class = "phs-page-heading", heading_text),
        toggle_for_heading
      )
    } else {
      htmltools::tags$h1(class = "phs-page-heading", heading_text)
    }
  } else {
    NULL
  }

  if (!is.null(filter_panel_result)) {
    page_content <- htmltools::tags$main(
      id    = paste0("main-content-", page_id),
      class = "phs-main-content",
      role  = "main",
      heading_ui,
      filter_panel_result$ui,
      htmltools::tagList(child_uis)
    )
  } else {
    page_content <- htmltools::tags$main(
      id    = paste0("main-content-", page_id),
      class = "phs-main-content",
      role  = "main",
      heading_ui,
      htmltools::tagList(child_uis)
    )
  }

  page_ui <- bslib::nav_panel(
    title = x$title,
    value = page_id,
    icon = icon_el,
    page_content
  )

  # Compose server functions (children + filter panel)
  all_servers <- children_results
  if (!is.null(filter_panel_result$server)) {
    all_servers <- c(list(list(server = filter_panel_result$server)), all_servers)
  }

  combined_server <- compose_servers(all_servers)

  list(ui = page_ui, server = combined_server, page_id = page_id)
}


# ==============================================================================
# phs_topic -> bslib::nav_menu (dropdown of child nav_panels)
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_topic <- function(x, ns = shiny::NS(NULL),
                                  context = list(), ...) {
  topic_id <- x$id %||% generate_nav_id(x$title)

  # Materialise child pages with parent context for hierarchical IDs
  children_results <- lapply(seq_along(x$children), function(i) {
    child_context <- utils::modifyList(context, list(
      page_index = paste0(context$page_index %||% 1L, "_", i),
      parent_id = topic_id
    ))
    materialise(x$children[[i]], ns = ns, context = child_context)
  })

  # Build nav_menu containing child nav_panels
  icon_el <- if (!is.null(x$icon)) {
    bsicons::bs_icon(x$icon)
  } else {
    NULL
  }

  topic_ui <- do.call(
    bslib::nav_menu,
    c(
      list(title = x$title, icon = icon_el, value = topic_id),
      lapply(children_results, function(r) r$ui)
    )
  )

  # Don't compose child servers - return them individually so each can be
  # wrapped in its own moduleServer() with the correct page_id
  # This prevents namespace mismatches where child page UI uses page_id
  # but server runs in topic_id module context
  list(
    ui = topic_ui,
    server = NULL,  # No server for topic itself
    page_id = topic_id,
    child_pages = children_results  # Return children for individual wrapping
  )
}

# ==============================================================================
# materialise.phs_control_panel - always-visible inputs + action buttons
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_control_panel <- function(x, ns = shiny::NS(NULL),
                                          context = list(), ...) {
  scope      <- context$scope %||% "page"
  page_id    <- context$page_id %||% "page"
  batch_mode <- identical(x$mode, "batch")

  # Component scope: filters isolated to {component_id}_filter_* keys so they
  # don't bleed into apply_page_filters() which only scans {page_id}_filter_*.
  # Switches always use the page-scoped key so get_switch_value() works.
  filter_prefix <- if (scope == "component") {
    paste0(context$component_id, "_filter_")
  } else {
    paste0(page_id, "_filter_")
  }
  switch_prefix <- paste0(page_id, "_switch_")

  filter_context <- c(context, list(
    scope         = scope,
    filter_prefix = filter_prefix,
    switch_prefix = switch_prefix
  ))

  # Global items injected into this panel (from context, set by materialise.phs_page)
  global_items        <- context$global_items %||% list()
  global_filter_items <- Filter(function(f) !inherits(f, "phs_switch"), global_items)
  global_switch_items <- Filter(function(f)  inherits(f, "phs_switch"), global_items)

  # Page-level items from the descriptor
  page_items        <- x$items
  page_filter_items <- Filter(function(f) !inherits(f, "phs_switch"), page_items)
  page_switch_items <- Filter(function(f)  inherits(f, "phs_switch"), page_items)

  # All items combined (global first, then page)
  all_items    <- c(global_items, page_items)
  filter_items <- c(global_filter_items, page_filter_items)
  switch_items <- c(global_switch_items, page_switch_items)

  optional_page_items   <- Filter(function(f) isTRUE(f$optional), page_filter_items)
  optional_global_items <- Filter(function(f) isTRUE(f$optional), global_filter_items)
  has_optional          <- length(optional_page_items) > 0 || length(optional_global_items) > 0

  # Materialise global items with a global key prefix directly (no namespace here;
  # inputs are namespaced by the page module's ns function passed in as `ns`)
  global_item_results <- lapply(global_items, function(f) {
    materialise(f, ns = ns, context = c(filter_context, list(
      filter_prefix = "global_filter_",
      switch_prefix = "global_switch_"
    )))
  })

  # Materialise page-level items normally
  page_item_results <- lapply(page_items, function(f) {
    materialise(f, ns = ns, context = filter_context)
  })

  all_item_results <- c(global_item_results, page_item_results)
  item_uis         <- lapply(all_item_results, `[[`, "ui")
  item_servers     <- Filter(Negate(is.null), lapply(all_item_results, `[[`, "server"))

  # Panel aria-label: the panel always holds controls (filters + switches).
  panel_label <- "Page controls"

  # -- Helper to wrap a filter item with a clear button ------------------------
  wrap_filter_item <- function(f, ui) {
    if (inherits(f, "phs_switch")) return(ui)
    clear_btn <- htmltools::tags$button(
      type               = "button",
      class              = "phs-filter-clear-btn d-none",
      title              = "Clear filter",
      `data-filter-id`   = ns(f$id),
      `data-shiny-input` = ns("clear_filter"),
      `data-filter-name` = f$id,
      `aria-label`       = paste("Clear", f$label, "filter"),
      bsicons::bs_icon("x-circle")
    )
    htmltools::tags$div(
      class = "phs-filter-item-wrapper",
      clear_btn,
      ui
    )
  }

  # -- Build input item tags (with optional wrappers) ---------------------------
  # For global items: no optional wrapper (they use a different visibility path)
  global_input_items <- lapply(seq_along(global_items), function(i) {
    f  <- global_items[[i]]
    ui <- item_uis[[i]]
    wrap_filter_item(f, ui)
  })

  # For page items: wrap optionals in .phs-optional-filter-wrapper
  page_input_items <- lapply(seq_along(page_items), function(i) {
    f  <- page_items[[i]]
    ui <- item_uis[[length(global_items) + i]]
    ui <- wrap_filter_item(f, ui)
    if (isTRUE(f$optional)) {
      htmltools::tags$div(
        class            = "phs-optional-filter-wrapper d-none",
        `data-filter-id` = f$id,
        ui
      )
    } else {
      ui
    }
  })

  # Global filters always appear first, followed by page-level filters.
  # No group labels in the panel - filters render as a flat inline list.
  input_items <- c(global_input_items, page_input_items)

  # -- Actions: Apply (batch) + Edit filters (optional) + Reset ----------------
  has_filters <- length(filter_items) > 0

  # Build grouped optional filter rows for the edit-filters dropdown
  make_edit_row <- function(f) {
    htmltools::tags$li(
      id    = ns(paste0("edit_filter_row_", f$id)),
      class = "phs-edit-filter-row",
      role  = "listitem",
      htmltools::tags$span(class = "phs-edit-filter-label", f$label),
      htmltools::tags$button(
        type               = "button",
        class              = "btn btn-sm btn-outline-primary phs-filter-edit-item phs-edit-add-btn",
        `data-filter-id`   = f$id,
        `data-shiny-input` = ns("edit_filter"),
        `data-action`      = "add",
        `aria-label`       = paste("Add filter:", f$label),
        bsicons::bs_icon("plus"), " Add"
      ),
      htmltools::tags$button(
        type               = "button",
        class              = "btn btn-sm btn-outline-danger phs-filter-edit-item phs-edit-remove-btn d-none",
        `data-filter-id`   = f$id,
        `data-shiny-input` = ns("edit_filter"),
        `data-action`      = "remove",
        `aria-label`       = paste("Remove filter:", f$label),
        bsicons::bs_icon("dash"), " Remove"
      )
    )
  }

  edit_filters_ui <- if (has_optional) {
    # Build dropdown rows, adding group headings only when both groups have optional items
    dropdown_rows <- list()
    if (length(optional_global_items) > 0 && length(optional_page_items) > 0) {
      dropdown_rows <- c(
        dropdown_rows,
        list(htmltools::tags$li(
          class = "phs-edit-filter-group-heading",
          role  = "presentation",
          "App filters"
        )),
        lapply(optional_global_items, make_edit_row),
        list(htmltools::tags$li(
          class = "phs-edit-filter-group-heading",
          role  = "presentation",
          "Page filters"
        )),
        lapply(optional_page_items, make_edit_row)
      )
    } else {
      dropdown_rows <- lapply(c(optional_global_items, optional_page_items), make_edit_row)
    }

    htmltools::tags$div(
      class = "dropdown d-inline-block",
      htmltools::tags$button(
        type                 = "button",
        class                = "btn btn-sm btn-outline-primary dropdown-toggle phs-edit-filters-btn",
        `data-bs-toggle`     = "dropdown",
        `data-bs-auto-close` = "outside",
        `aria-expanded`      = "false",
        `aria-label`         = "Edit filters \u2014 choose which filters to show",
        bsicons::bs_icon("sliders"), " Edit filters"
      ),
      htmltools::tags$ul(
        class        = "dropdown-menu dropdown-menu-end phs-edit-filters-menu",
        role         = "list",
        `aria-label` = "Available filters",
        htmltools::tagList(dropdown_rows)
      )
    )
  } else {
    NULL
  }

  actions_ui <- if (has_filters) {
    htmltools::tags$div(
      class = "phs-control-actions",

      if (batch_mode) {
        shiny::actionButton(
          ns("apply_filters"),
          label = htmltools::tagList(bsicons::bs_icon("check2"), " Apply filters"),
          class = "btn btn-sm btn-primary phs-apply-btn d-none"
        )
      },

      edit_filters_ui,

      htmltools::tags$div(
        id    = ns("filter_reset_group"),
        class = "phs-filter-footer-reset-group d-none",
        htmltools::tags$button(
          type                      = "button",
          class                     = "btn btn-sm btn-outline-secondary phs-filter-reset-btn",
          `data-phs-confirm-target` = ns("reset_confirm"),
          `aria-label`              = "Reset all filters to their defaults",
          bsicons::bs_icon("arrow-counterclockwise"), " Reset"
        ),
        htmltools::tags$div(
          id    = ns("reset_confirm"),
          class = "phs-reset-confirm-panel d-none",
          htmltools::tags$span(class = "phs-reset-confirm-text", "Reset all filters?"),
          htmltools::tags$button(
            type  = "button",
            class = "btn btn-sm btn-outline-secondary phs-reset-cancel-btn",
            "Cancel"
          ),
          shiny::actionButton(
            ns("do_reset"),
            label = "Reset filters",
            class = "btn btn-sm btn-danger"
          )
        )
      )
    )
  } else {
    NULL
  }

  # -- Full UI ------------------------------------------------------------------
  body_id            <- ns("control_body")
  has_multiple_items <- length(all_items) > 1

  # Toggle button: rendered only when multiple items exist.
  # CSS hides it on desktop; JS collapses/expands the body div on mobile.
  # The count badge (.phs-toggle-count) is updated by JS as filters activate.
  toggle_btn <- if (has_multiple_items) {
    htmltools::tags$button(
      type                       = "button",
      class                      = "phs-control-toggle",
      `data-phs-collapse-target` = body_id,
      `aria-expanded`            = "true",
      `aria-controls`            = body_id,
      htmltools::tags$span(
        class = "phs-control-toggle-label",
        htmltools::tags$span(class = "phs-control-toggle-text", "Filters"),
        htmltools::tags$span(
          class       = "phs-toggle-count d-none",
          `aria-live` = "polite",
          `aria-atomic` = "true"
        )
      ),
      htmltools::tags$span(
        class         = "phs-control-toggle-icon",
        `aria-hidden` = "true",
        bsicons::bs_icon("chevron-down")
      )
    )
  } else {
    NULL
  }

  # The collapsible body holds both inputs and actions. On mobile, JS hides
  # the whole body; on desktop the body is always visible.
  control_body <- htmltools::tags$div(
    class = "phs-control-body",
    id    = body_id,
    htmltools::tags$div(
      class = "phs-control-inputs",
      htmltools::tagList(input_items)
    ),
    actions_ui
  )

  # Panel classes: --collapsible added when a toggle is rendered so CSS can
  # apply the mobile background frame only to panels that have a toggle.
  panel_class <- paste(
    "phs-control-panel",
    paste0("phs-control-panel--", scope),
    if (has_multiple_items) "phs-control-panel--collapsible" else NULL
  )

  # toggle_btn is returned separately so the page materialiser can place it
  # alongside the page <h1> heading rather than inside the control panel.
  # The panel div no longer contains the toggle button.
  ui <- htmltools::tagList(
    htmltools::tags$div(
      class               = panel_class,
      `data-filter-mode`  = x$mode,
      `data-filter-scope` = scope,
      role                = "region",
      `aria-label`        = panel_label,

      control_body,

      htmltools::tags$div(
        class         = "visually-hidden",
        role          = "status",
        `aria-live`   = "polite",
        `aria-atomic` = "true",
        id            = ns("filter_announcer")
      )
    ),
    phs_control_panel_dependency()
  )

  # -- Server -------------------------------------------------------------------
  server <- function(input, output, session) {
    # Universal reactive state owned by the panel server. added_rv tracks
    # which optional filters have been added via the edit-filters menu;
    # last_applied_rv stores the most recent applied raw input value (used
    # by reset handlers below to revert to the post-apply value, which in
    # instant mode equals the descriptor default).
    added_rv        <- shiny::reactiveValues()
    last_applied_rv <- shiny::reactiveValues()
    for (f in c(page_filter_items, global_filter_items)) {
      last_applied_rv[[f$id]] <- get_default_input_value(f)
    }
    for (f in page_filter_items) {
      if (isTRUE(f$optional)) added_rv[[f$id]] <- FALSE
    }

    # Run individual item servers (registers initial session$userData reactives).
    # NOTE: for global filter items, these servers write session$userData[["global_filter_*"]]
    # with a reactive reading from the local namespaced input. Those writes are
    # intentionally overridden below so the key always reads from the
    # authoritative source (staged_rv in batch mode; global_filter_rv otherwise).
    for (srv in item_servers) srv(input, output, session)

    # -- Mode-specific session$userData wiring ---------------------------------
    # Batch mode delegates everything that touches staged values, the Apply
    # observer, and the unsaved indicator to filter_batch_manager. In instant
    # mode there's no staging; the panel server only needs to gate optional
    # page filters by added_rv and re-route global keys to read from
    # global_filter_rv (the cross-page source of truth).
    staged_rv <- if (batch_mode) {
      filter_batch_manager(
        input               = input,
        session             = session,
        ns                  = ns,
        page_filter_items   = page_filter_items,
        global_filter_items = global_filter_items,
        added_rv            = added_rv,
        last_applied_rv     = last_applied_rv,
        filter_prefix       = filter_prefix
      )
    } else {
      # Instant mode: gate optional page filters by added_rv. A non-optional
      # page filter doesn't need an override - the individual filter server
      # already registered the right session$userData reactive reading
      # input directly.
      for (f in page_filter_items) {
        if (!isTRUE(f$optional)) next
        local({
          filter <- f
          fid    <- filter$id
          fkey   <- paste0(filter_prefix, fid)
          session$userData[[fkey]] <- shiny::reactive({
            if (!isTRUE(added_rv[[fid]])) return(NULL)
            build_filter_spec(filter, read_filter_input(input, filter))
          })
        })
      }
      # Global filters: every page reads from the authoritative cross-page
      # store global_filter_rv, not from its own namespaced input.
      for (f in global_filter_items) {
        local({
          fid  <- f$id
          fkey <- paste0("global_filter_", fid)
          session$userData[[fkey]] <- shiny::reactive({
            rv <- session$userData$global_filter_rv
            if (is.null(rv)) return(NULL)
            rv[[fid]]
          })
        })
      }
      NULL
    }

    # -- Global filter handling: nav-gated writes + restore on nav --------------
    # Each page has its own namespaced copies of the global filter inputs.
    # Instant mode:  the ACTIVE page writes to global_filter_rv on each input change.
    # Batch mode:    writes to global_filter_rv are deferred to Apply (same as page
    #                filters); the batch manager owns staged_rv during the wait.
    # Restore:       on navigation TO this page, inputs sync from global_filter_rv
    #                (committed state). In batch mode, staged_rv is also synced to
    #                the committed state so unapplied changes from the previous visit
    #                are discarded.
    for (f in global_filter_items) {
      local({
        filter <- f
        fid    <- filter$id

        # Instant mode only: write directly to global_filter_rv on input change.
        # In batch mode, global filters are committed to global_filter_rv via Apply.
        # NB: shiny::bindEvent() captures its `...` arguments as UNEVALUATED
        # expressions, so the input[[...]] reads must appear as direct
        # arguments (not pre-collected into a list) to avoid evaluating
        # them outside a reactive context.
        if (!batch_mode) {
          if (inherits(filter, "phs_filter_range")) {
            shiny::observe({
              nav_rv <- session$userData$nav_rv
              if (is.null(nav_rv) || nav_rv() != page_id) return()
              rv <- session$userData$global_filter_rv
              if (is.null(rv)) return()
              rv[[fid]] <- build_filter_spec(filter, read_filter_input(input, filter))
            }) |> shiny::bindEvent(
              input[[paste0(fid, "_min")]],
              input[[paste0(fid, "_max")]],
              ignoreInit = TRUE
            )
          } else {
            shiny::observe({
              nav_rv <- session$userData$nav_rv
              if (is.null(nav_rv) || nav_rv() != page_id) return()
              rv <- session$userData$global_filter_rv
              if (is.null(rv)) return()
              rv[[fid]] <- build_filter_spec(filter, read_filter_input(input, filter))
            }) |> shiny::bindEvent(input[[fid]], ignoreInit = TRUE)
          }
        }

        # Restore this page's input from committed global_filter_rv on nav.
        # Also sync staged_rv in batch mode so unapplied changes are discarded.
        shiny::observeEvent(
          session$userData$nav_rv(),
          {
            if (session$userData$nav_rv() != page_id) return()
            rv <- session$userData$global_filter_rv
            if (is.null(rv)) return()
            current_spec <- shiny::isolate(rv[[fid]])
            current_val  <- spec_to_input_value(current_spec, filter)
            reset_single_filter(session, filter, current_val)
            if (batch_mode) {
              staged_rv[[fid]]       <- current_spec
              last_applied_rv[[fid]] <- current_val
            }
          },
          ignoreInit = TRUE
        )
      })
    }

    # Store component-scoped filter descriptors in session$userData so
    # apply_component_filters() can find them on the consumer side.
    if (scope == "component") {
      comp_id <- context$component_id
      session$userData[[paste0(comp_id, "_filter_descriptors")]] <- page_filter_items
      session$userData[[paste0(comp_id, "_filter_ids")]] <-
        vapply(page_filter_items, `[[`, character(1), "id")
    }

    # -- Reset all filters ------------------------------------------------------
    if (has_filters) {
      shiny::observeEvent(input[["do_reset"]], {
        for (f in filter_items) {
          reset_single_filter(session, f)
          if (isTRUE(f$optional) && f$id %in% vapply(page_filter_items, `[[`, character(1), "id")) {
            added_rv[[f$id]] <- FALSE
            session$sendCustomMessage("phs_edit_filter_state", list(
              row_id = ns(paste0("edit_filter_row_", f$id)),
              active = FALSE
            ))
          }
          if (batch_mode) {
            staged_rv[[f$id]] <- NULL
            last_applied_rv[[f$id]] <- get_default_input_value(f)
          }
        }
        # Reset global filter rv values too
        rv <- session$userData$global_filter_rv
        if (!is.null(rv)) {
          for (f in global_filter_items) rv[[f$id]] <- NULL
        }
        for (f in filter_items) {
          session$sendCustomMessage("phs_filter_single_active", list(
            btn_filter_id = ns(f$id),
            active        = FALSE
          ))
        }
        session$sendCustomMessage("phs_filter_reset_done", list(
          group_id     = ns("filter_reset_group"),
          announcer_id = ns("filter_announcer")
        ))
      }, ignoreNULL = TRUE)

      shiny::observe({
        any_active <- any(vapply(filter_items, function(f) {
          if (isTRUE(f$optional) &&
              f$id %in% vapply(page_filter_items, `[[`, character(1), "id") &&
              !isTRUE(added_rv[[f$id]])) return(FALSE)
          val  <- read_filter_input(input, f)
          spec <- tryCatch(build_filter_spec(f, val), error = function(e) NULL)
          is_active <- !is.null(spec)
          session$sendCustomMessage("phs_filter_single_active", list(
            btn_filter_id = ns(f$id),
            active        = is_active
          ))
          is_active
        }, logical(1)))
        session$sendCustomMessage("phs_filter_reset_visibility", list(
          group_id = ns("filter_reset_group"),
          show     = any_active
        ))
      })

      shiny::observeEvent(input[["clear_filter"]], {
        fid <- input[["clear_filter"]]
        if (is.null(fid) || fid == "") return()
        matched <- Filter(function(f) f$id == fid, filter_items)
        if (length(matched) == 0) return()
        reset_single_filter(session, matched[[1]])
        if (batch_mode) {
          staged_rv[[fid]] <- NULL
          last_applied_rv[[fid]] <- get_default_input_value(matched[[1]])
        }
        # Reset global rv if clearing a global filter
        if (fid %in% vapply(global_filter_items, `[[`, character(1), "id")) {
          rv <- session$userData$global_filter_rv
          if (!is.null(rv)) rv[[fid]] <- NULL
        }
      }, ignoreNULL = TRUE, ignoreInit = TRUE)
    }

    # -- Optional filter: toggle via "Edit filters" panel ----------------------
    optional_page_ids <- vapply(optional_page_items, `[[`, character(1), "id")
    shiny::observeEvent(input[["edit_filter"]], {
      evt    <- input[["edit_filter"]]
      fid    <- evt$id
      action <- evt$action
      if (is.null(fid) || fid == "" || !fid %in% optional_page_ids) return()

      if (identical(action, "add")) {
        added_rv[[fid]] <- TRUE
        session$sendCustomMessage("phs_edit_filter_state", list(
          row_id = ns(paste0("edit_filter_row_", fid)),
          active = TRUE
        ))
      } else {
        added_rv[[fid]] <- FALSE
        reset_single_filter(session,
          Filter(function(f) f$id == fid, optional_page_items)[[1]])
        if (batch_mode) staged_rv[[fid]] <- NULL
        session$sendCustomMessage("phs_edit_filter_state", list(
          row_id = ns(paste0("edit_filter_row_", fid)),
          active = FALSE
        ))
      }
    }, ignoreNULL = TRUE, ignoreInit = TRUE)

    # -- ARIA live announcer ----------------------------------------------------
    shiny::observe({
      parts <- character(0)
      for (f in filter_items) {
        if (isTRUE(f$optional) &&
            f$id %in% vapply(page_filter_items, `[[`, character(1), "id") &&
            !isTRUE(added_rv[[f$id]])) next
        val  <- read_filter_input(input, f)
        spec <- tryCatch(build_filter_spec(f, val), error = function(e) NULL)
        if (!is.null(spec)) {
          val_text <- if (length(val) == 2 &&
                          (inherits(val, "Date") || (is.numeric(val) &&
                           !identical(spec$operator, "%in%")))) {
            paste(val, collapse = " \u2013 ")
          } else {
            paste(as.character(val), collapse = ", ")
          }
          parts <- c(parts, paste0(f$label, ": ", val_text))
        }
      }
      msg <- if (length(parts) == 0) "No filters active"
             else paste("Filters applied:", paste(parts, collapse = "; "))
      session$sendCustomMessage("phs_filter_announce", list(
        announcer_id = ns("filter_announcer"),
        text         = msg
      ))
    })
  }

  # toggle is returned separately so the page materialiser can place it
  # alongside the page heading. NULL when the panel has only one item
  # (non-collapsible) and no toggle button is needed.
  list(ui = ui, server = server, toggle = toggle_btn)
}

