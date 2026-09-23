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
# Shared helpers
# ==============================================================================

# Resolve the page-level control panel for both phs_page and phs_dashboard.
#
# `x$controls` may be one of:
#   NULL                    smart default - render an implicit panel iff
#                           `context$global_controls` is set.
#   FALSE                   opt out - never render a panel. Warns when
#                           globals exist and would silently mutate the
#                           data behind this page's components.
#   phs_control_panel(...)  use as-is.
#
# Returns a list:
#   effective_controls    the resolved descriptor (or NULL)
#   filter_panel_result   materialise() output for the panel (or NULL)
#   filter_descriptors    page-scoped filter items, passed downstream
#                         so child components can build captions
resolve_page_controls <- function(x, page_id, page_ns, context) {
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
    phs_control_panel()
  } else {
    NULL
  }

  filter_panel_result <- NULL
  if (!is.null(effective_controls)) {
    panel_context <- c(context, list(
      component_type = "filter_panel",
      page_id        = page_id
    ))
    if (!isFALSE(effective_controls$global_controls) && globals_declared) {
      panel_context$global_items <- context$global_controls
    }
    filter_panel_result <- materialise(
      effective_controls,
      ns      = page_ns,
      context = panel_context
    )
  }

  filter_descriptors <- if (!is.null(effective_controls)) {
    effective_controls$items
  } else {
    list()
  }

  list(
    effective_controls  = effective_controls,
    filter_panel_result = filter_panel_result,
    filter_descriptors  = filter_descriptors
  )
}

#' Lay out a page's header, contents list, content and filter sidebar
#'
#' @description
#' A page with a contents list or a filter sidebar is a grid, with the page
#' header lifted out of \code{<main>} so it spans the columns. A page with
#' neither is \code{<main>} alone, with the header as its first child. The
#' grid records the width at which the contents list becomes a column, which
#' is wider when a sidebar shares the row.
#'
#' @param page_id Character.
#' @param header The page header tag.
#' @param toc_aside Contents list tag or \code{NULL}.
#' @param main_children List of tags for \code{<main>}, without the header.
#' @param sidebar Filter sidebar tag or \code{NULL}.
#' @param sidebar_id Character or \code{NULL}. The sidebar's id, for the
#'   drawer button.
#' @param main_class Character. Classes for \code{<main>}.
#'
#' @return A tag.
#' @keywords internal
assemble_page_grid <- function(page_id, header, toc_aside, main_children,
                               sidebar = NULL, sidebar_id = NULL,
                               main_class = "phs-main-content") {
  has_grid <- !is.null(toc_aside) || !is.null(sidebar)
  drawer_button <- if (!is.null(sidebar)) build_filter_drawer_button(sidebar_id)

  main_content <- do.call(
    htmltools::tags$main,
    c(
      list(id = paste0("main-content-", page_id), class = main_class, role = "main"),
      if (!has_grid) list(header),
      list(drawer_button),
      main_children
    )
  )

  if (!has_grid) {
    return(main_content)
  }

  htmltools::tags$div(
    class = paste(
      c(
        "phs-page-grid",
        if (!is.null(toc_aside)) "phs-page-grid--toc",
        if (!is.null(sidebar)) "phs-page-grid--filters"
      ),
      collapse = " "
    ),
    `data-phs-toc-wide` = if (!is.null(sidebar)) "1400" else "992",
    header,
    toc_aside,
    main_content,
    sidebar
  )
}


# ==============================================================================
# phs_section -> heading + layout container
# ==============================================================================

#' @rdname materialise
#' @keywords internal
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

  # Apply the section's child-flow layout:
  #
  #   "rows"    -> a single vertical stack, `columns` is ignored
  #   "columns" -> columns, wrap row-first (left-to-right). The
  #                `columns` parameter sets the visual column count.
  #   "grid"    -> auto-fit: tracks adapt to viewport via `auto-fit`.
  #
  # `data-columns` carries the column count; SCSS has the standardised
  # responsive collapse. Overrides are out of scope for consistency.
  layout_style <- "--phs-flow: row;"

  layout_classes <- paste0(
    "phs-section__layout phs-section__layout--", x$layout
  )

  effective_cols <- if (x$layout == "rows") 1L else x$columns

  # A section whose children are all KPIs renders into a dedicated CSS-subgrid
  # grid: cards must be direct children of the grid that defines the row for the
  # subgrid alignment to resolve, so bypassing the generic section layout.
  all_kpis <- length(x$children) > 0 && all(vapply(x$children, function(child) {
    inherits(child, "phs_kpi")
  }, logical(1)))

  section_content <- if (all_kpis) {
    htmltools::tags$div(class = "phs-kpi-grid", !!!child_uis)
  } else {
    htmltools::tags$div(
      class          = layout_classes,
      `data-columns` = effective_cols,
      `data-layout`  = x$layout,
      style          = layout_style,
      !!!child_uis
    )
  }

  # Description
  description_ui <- if (!is.null(x$description)) {
    htmltools::tags$p(class = "phs-section-description", x$description)
  } else {
    NULL
  }

  # Dashboard-grid placement
  on_grid <- isTRUE(context$on_dashboard_grid)
  span <- if (on_grid) (x$span %||% 12L) else NULL

  classes <- "phs-section"
  if (is.null(x$title) && is.null(x$description)) {
    classes <- paste(classes, "phs-section--headerless")
  }

  section_attrs <- list(class = classes)
  if (!is.null(span)) {
    section_attrs$`data-span` <- span
    section_attrs$style <- paste0("--phs-span: ", span, ";")
  }

  # Heading is omitted when title is NULL for layout-only sections
  heading_ui <- if (!is.null(x$title)) {
    htmltools::tags$h2(class = "phs-section-heading", x$title)
  } else {
    NULL
  }

  ui <- do.call(
    htmltools::tags$section,
    c(
      section_attrs,
      list(heading_ui, description_ui, section_content)
    )
  )

  # Compose child server functions
  combined_server <- compose_servers(children_results)

  materialised(ui, combined_server)
}


# ==============================================================================
# phs_page -> bslib::nav_panel
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_page <- function(x, ns = shiny::NS(NULL),
                                 context = list(), ...) {
  page_id <- x$id %||% generate_nav_id(
    x$title,
    parent = context$parent_id
  )
  # The route is the URL-facing presentation of the id. `x$route` is the
  # seam for a future per-page override. With an explicit `id` the route
  # defaults to that id (the URL pages had before this split).
  route <- x$route %||% x$id %||% generate_route_path(
    x$title,
    parent = context$parent_route
  )
  page_ns <- shiny::NS(page_id)

  # Resolve the effective control panel via the shared helper so
  # phs_page and phs_dashboard share one source of truth for the
  # smart-default / FALSE / explicit-panel logic.
  controls_bundle <- resolve_page_controls(x, page_id, page_ns, context)
  effective_controls <- controls_bundle$effective_controls
  filter_panel_result <- controls_bundle$filter_panel_result
  filter_descriptors <- controls_bundle$filter_descriptors

  # Materialise all children.
  #
  # The child context narrows the parent rather than replacing it.
  # Page-specific keys are overridden, but everything the app set
  # (app_meta, app_data, current_data_release, global_controls) is
  # preserved. Rebuilding this list from scratch drops app-level fields
  # silently - the symptom is a NULL at a leaf materialiser, never an
  # error. This behaviour is checked by
  # tests/testthat/test-context-contract.R.
  children_results <- lapply(seq_along(x$children), function(i) {
    child_context <- utils::modifyList(context, list(
      page_index          = context$page_index %||% 1L,
      section_index       = i,
      item_index          = 1L,
      has_filters         = !is.null(effective_controls),
      page_id             = page_id,
      filter_descriptors  = filter_descriptors
    ))
    materialise(x$children[[i]], ns = page_ns, context = child_context)
  })

  child_uis <- lapply(children_results, function(r) r$ui)

  # -- Page-level TOC (opt-in via phs_page(toc = TRUE)) -----------------------
  # Build the TOC sidebar and retrieve the position-keyed anchor IDs.
  # The IDs are injected onto each titled top-level section's <section>
  # tag with tagAppendAttributes() so anchor links in the sidebar
  # resolve to the right element. We do this here rather than threading
  # IDs through child contexts to keep materialise.phs_section free of
  # TOC awareness - TOC is a phs_page concern.
  toc_bundle <- if (isTRUE(x$toc)) {
    build_toc_from_page(x, page_id = page_id)
  } else {
    list(aside = NULL, section_ids = character(0))
  }

  if (length(toc_bundle$section_ids) > 0L) {
    for (pos_str in names(toc_bundle$section_ids)) {
      i <- as.integer(pos_str)
      child_uis[[i]] <- htmltools::tagAppendAttributes(
        child_uis[[i]],
        id = toc_bundle$section_ids[[pos_str]]
      )
    }
  }

  # Build the nav_panel
  icon_el <- if (!is.null(x$icon)) {
    bsicons::bs_icon(x$icon)
  } else {
    NULL
  }

  # The per-page <header> is the introductory content for <main> - the page's
  # H1 sits in <header>, there is one H1 per page (WCAG 1.3.1).
  #
  # Two header variants:
  #   * Home page - full publication header (eyebrow with publication info
  #     + display H1 + right-aligned subtype badge + lede + meta-strip).
  #   * Non-home page - compact header (app-title eyebrow + standard H1
  #     + optional page-level subtitle + right-aligned subtype badge).
  is_home <- !is.null(context$home_page_id) &&
    identical(page_id, context$home_page_id)
  page_header_ui <- if (is_home) {
    phs_home_header_internal(context)
  } else {
    phs_page_header_internal(context, x)
  }

  sidebar_ui <- if (!is.null(filter_panel_result)) filter_panel_result$ui
  page_body <- htmltools::tagList(
    assemble_page_grid(
      page_id = page_id,
      header = page_header_ui,
      toc_aside = toc_bundle$aside,
      main_children = child_uis,
      sidebar = sidebar_ui,
      sidebar_id = page_ns("filter_sidebar")
    ),
    if (!is.null(toc_bundle$aside)) phs_toc_dependency()
  )

  page_ui <- bslib::nav_panel(
    title = x$title,
    value = page_id,
    icon = icon_el,
    page_body
  )

  # Compose server functions (children + filter panel)
  all_servers <- children_results
  if (!is.null(filter_panel_result$server)) {
    all_servers <- c(list(list(server = filter_panel_result$server)), all_servers)
  }

  combined_server <- compose_servers(all_servers)

  materialised(page_ui, combined_server, page_id = page_id, route = route)
}


# ==============================================================================
# phs_topic -> bslib::nav_menu (dropdown of child nav_panels)
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_topic <- function(x, ns = shiny::NS(NULL),
                                  context = list(), ...) {
  topic_id <- x$id %||% generate_nav_id(x$title)
  topic_route <- x$route %||% x$id %||% generate_route_path(x$title)

  # Materialise child pages with parent context for hierarchical IDs (id-safe)
  # and parent route (URL path). Both are threaded explicitly so hierarchy is
  # never parsed out of an id.
  children_results <- lapply(seq_along(x$children), function(i) {
    child_context <- utils::modifyList(context, list(
      page_index = paste0(context$page_index %||% 1L, "_", i),
      parent_id = topic_id,
      parent_route = topic_route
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
  materialised(
    topic_ui,
    server      = NULL, # a topic has no server of its own
    page_id     = topic_id,
    child_pages = children_results # wrapped individually by the caller
  )
}

# ==============================================================================
# materialise.phs_control_panel - always-visible inputs + action buttons
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_control_panel <- function(x, ns = shiny::NS(NULL),
                                          context = list(), ...) {
  scope <- context$scope %||% "page"
  page_id <- context$page_id %||% "page"
  batch_mode <- identical(x$mode, "batch")

  # Component scope: filters isolated to {component_id}_filter_* keys so they
  # don't bleed into apply_page_filters() which only scans {page_id}_filter_*.
  filter_prefix <- if (scope == "component") {
    paste0(context$component_id, "_filter_")
  } else {
    paste0(page_id, "_filter_")
  }
  # Component switches are keyed by component, so two components holding a
  # switch with the same label keep separate values.
  # phs_get_switch_value() looks for the component key first.
  switch_prefix <- if (scope == "component") {
    paste0(context$component_id, "_switch_")
  } else {
    paste0(page_id, "_switch_")
  }

  filter_context <- c(context, list(
    scope         = scope,
    filter_prefix = filter_prefix,
    switch_prefix = switch_prefix
  ))

  # Global items injected into this panel (from context, set by materialise.phs_page)
  global_items <- context$global_items %||% list()
  global_filter_items <- Filter(function(f) !inherits(f, "phs_switch"), global_items)

  # Page-level items from the descriptor
  page_items <- x$items
  page_filter_items <- Filter(function(f) !inherits(f, "phs_switch"), page_items)

  # All items combined (global first, then page)
  all_items <- c(global_items, page_items)
  filter_items <- c(global_filter_items, page_filter_items)

  # Uniqueness check - every control must have a distinct ID.
  # IDs auto-generate from `label` so two controls sharing a label collide here
  # and the error message points the app producer at the simplest fix.
  validate_descriptor_ids(all_items, scope_label = "control panel")

  optional_page_items <- Filter(function(f) isTRUE(f$optional), page_filter_items)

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
  item_uis <- lapply(all_item_results, `[[`, "ui")
  item_servers <- Filter(Negate(is.null), lapply(all_item_results, `[[`, "server"))

  # -- Helper to wrap a filter item with a clear button ------------------------
  wrap_filter_item <- function(f, ui) {
    if (inherits(f, "phs_switch")) {
      return(ui)
    }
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
    # Compound descriptors (scoped) need more room than the default
    # per-filter cap allows - two sub-inputs plus an arrow separator.
    wrapper_class <- if (inherits(f, "phs_filter_select_scoped")) {
      "phs-filter-item-wrapper phs-filter-item-wrapper--wide"
    } else {
      "phs-filter-item-wrapper"
    }
    htmltools::tags$div(
      class = wrapper_class,
      clear_btn,
      ui
    )
  }

  # -- Build input item tags (with optional wrappers) ---------------------------
  # For global items: no optional wrapper (they use a different visibility path)
  global_input_items <- lapply(seq_along(global_items), function(i) {
    f <- global_items[[i]]
    ui <- item_uis[[i]]
    wrap_filter_item(f, ui)
  })

  # For page items: wrap optionals in .phs-optional-filter-wrapper
  page_input_items <- lapply(seq_along(page_items), function(i) {
    f <- page_items[[i]]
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

  # -- Actions: Apply (batch) + Edit filters (optional) + Reset ----------------
  has_filters <- length(filter_items) > 0

  # Build grouped optional filter rows for the edit-filters dropdown
  make_edit_row <- function(f) {
    htmltools::tags$li(
      id = ns(paste0("edit_filter_row_", f$id)),
      class = "phs-edit-filter-row",
      role = "listitem",
      htmltools::tags$span(class = "phs-edit-filter-label", f$label),
      htmltools::tags$button(
        type = "button",
        class = "btn btn-sm btn-outline-primary phs-filter-edit-item phs-edit-add-btn",
        `data-filter-id` = f$id,
        `data-shiny-input` = ns("edit_filter"),
        `data-action` = "add",
        `aria-label` = paste("Add filter:", f$label),
        bsicons::bs_icon("plus"), " Add"
      ),
      htmltools::tags$button(
        type = "button",
        class = "btn btn-sm btn-outline-danger phs-filter-edit-item phs-edit-remove-btn d-none",
        `data-filter-id` = f$id,
        `data-shiny-input` = ns("edit_filter"),
        `data-action` = "remove",
        `aria-label` = paste("Remove filter:", f$label),
        bsicons::bs_icon("dash"), " Remove"
      )
    )
  }

  # One "Edit filters" menu per sidebar group, listing only that group's
  # own optional filters. A menu built from both scopes and attached to
  # one group would let that group add a filter it cannot reset, so each
  # group gets its own menu and its own button id (`key`, the same key
  # the group and its reset button carry) rather than one shared id.
  build_edit_filters_menu <- function(items, key) {
    if (length(items) == 0L) {
      return(NULL)
    }
    htmltools::tags$div(
      class = "dropdown d-inline-block",
      htmltools::tags$button(
        type = "button",
        id = ns(paste0("edit_filters_btn_", key)),
        class = "btn btn-sm btn-outline-primary dropdown-toggle phs-edit-filters-btn",
        `data-bs-toggle` = "dropdown",
        `data-bs-auto-close` = "outside",
        `aria-expanded` = "false",
        `aria-label` = "Edit filters \u2014 choose which filters to show",
        bsicons::bs_icon("sliders"), " Edit filters"
      ),
      htmltools::tags$ul(
        class        = "dropdown-menu dropdown-menu-end phs-edit-filters-menu",
        role         = "list",
        `aria-label` = "Available filters",
        htmltools::tagList(lapply(items, make_edit_row))
      )
    )
  }

  apply_ui <- if (has_filters && batch_mode) {
    shiny::actionButton(
      ns("apply_filters"),
      label = htmltools::tagList(bsicons::bs_icon("check2"), " Apply filters"),
      class = "btn btn-sm btn-primary phs-apply-btn d-none"
    )
  } else {
    NULL
  }

  # A component toolbar has exactly one scope, so "Reset" says what it
  # does without the "all" the sidebar footer needs to distinguish its
  # one button from each group's own "Reset".
  reset_label <- if (scope == "component") "Reset" else "Reset all"
  reset_ui <- if (has_filters) {
    htmltools::tags$div(
      id = ns("filter_reset_group"),
      class = "phs-filter-footer-reset-group d-none",
      htmltools::tags$button(
        type = "button",
        class = "btn btn-sm btn-outline-secondary phs-filter-reset-btn",
        `data-phs-confirm-target` = ns("reset_confirm"),
        `aria-label` = paste0(reset_label, " filters to their defaults"),
        bsicons::bs_icon("arrow-counterclockwise"), paste0(" ", reset_label)
      ),
      htmltools::tags$div(
        id = ns("reset_confirm"),
        class = "phs-reset-confirm-panel d-none",
        htmltools::tags$span(
          class = "phs-reset-confirm-text", paste0(reset_label, " filters?")
        ),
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
  } else {
    NULL
  }

  # -- Full UI ------------------------------------------------------------------
  # The status region that announces filter changes is shared by both the
  # sidebar and the component toolbar, so it is built once here.
  announcer <- htmltools::tags$div(
    class = "visually-hidden", role = "status",
    `aria-live` = "polite", `aria-atomic` = "true",
    id = ns("filter_announcer")
  )

  # Whether global and page filters share one sidebar group. On a
  # one-page app "All pages" and "This page" would say the same thing.
  # With no global items at all (filters or switches) there is nothing
  # to put in a group of its own. `group_items` is built from this same
  # condition as the groups themselves, so the two are read from one
  # shared branch rather than two separate decisions that could drift.
  one_page <- identical(as.integer(context$content_page_count %||% 2L), 1L)
  merge_groups <- one_page || length(global_items) == 0L

  # Optional filters (toggled on or off via the "Edit filters" menu) are
  # a page-level feature only. phs_app(global_controls = ) rejects an
  # optional filter at build time, so the global group never gets its
  # own edit menu - there would be nothing for its Add/Remove buttons
  # to act on.
  groups_ui <- list()
  group_items <- list()
  if (scope != "component") {
    if (merge_groups) {
      groups_ui <- list(build_filter_group(ns, "page", "This page",
        items = c(global_input_items, page_input_items),
        extra = build_edit_filters_menu(optional_page_items, "page")
      ))
      group_items <- list(page = filter_items)
    } else {
      groups_ui <- Filter(Negate(is.null), list(
        build_filter_group(ns, "global", "All pages",
          items = global_input_items
        ),
        if (length(page_input_items) > 0L) {
          build_filter_group(ns, "page", "This page",
            items = page_input_items,
            extra = build_edit_filters_menu(optional_page_items, "page")
          )
        }
      ))
      group_items <- list(global = global_filter_items, page = page_filter_items)
    }
  }

  # Page and global filters render in a sidebar, one labelled group per
  # scope. Component filters render as a toolbar inside their own card,
  # so a control that only changes that card reads differently from one
  # that changes the whole page.
  ui <- if (scope == "component") {
    noun <- context$component_noun %||% "card"
    build_component_toolbar(
      label = paste0(toupper(substr(noun, 1, 1)), substring(noun, 2), " options"),
      inputs = c(global_input_items, page_input_items),
      actions = if (has_filters) htmltools::tags$div(class = "phs-control-actions", reset_ui),
      announcer = announcer
    )
  } else {
    build_filter_sidebar(
      ns, groups_ui,
      build_filter_footer(ns, apply_ui, if (has_filters) reset_ui, batch_mode),
      announcer
    )
  }
  ui <- htmltools::tagList(ui, phs_control_panel_dependency())

  # -- Server -------------------------------------------------------------------
  server <- function(input, output, session) {
    # Universal reactive state owned by the panel server. added_rv tracks
    # which optional filters have been added via the edit-filters menu;
    # last_applied_rv stores the most recent applied raw input value (used
    # by reset handlers below to revert to the post-apply value, which in
    # instant mode equals the descriptor default).
    added_rv <- shiny::reactiveValues()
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
        filter_prefix       = filter_prefix,
        group_ids           = lapply(group_items, function(items) {
          vapply(items, `[[`, character(1), "id")
        })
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
          fid <- filter$id
          fkey <- paste0(filter_prefix, fid)
          session$userData[[fkey]] <- shiny::reactive({
            if (!isTRUE(added_rv[[fid]])) {
              return(NULL)
            }
            val <- read_filter_input(input, filter)
            # A cleared range/date-range box can leave a stray NA on one
            # side. filter_range_val_cleared() catches this so it is
            # treated as "no filter" here, not passed to build_filter_spec().
            if (filter_range_val_cleared(filter, val)) {
              return(NULL)
            }
            build_filter_spec(filter, val)
          })
          record_filter_key(session, fkey, fid, filter_context)
        })
      }
      # Global filters: every page reads from the authoritative cross-page
      # store global_filter_rv, not from its own namespaced input.
      for (f in global_filter_items) {
        local({
          fid <- f$id
          fkey <- paste0("global_filter_", fid)
          session$userData[[fkey]] <- shiny::reactive({
            rv <- session$userData$global_filter_rv
            if (is.null(rv)) {
              return(NULL)
            }
            rv[[fid]]
          })
          record_filter_key(
            session, fkey, fid,
            list(filter_prefix = "global_filter_")
          )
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
        fid <- filter$id

        # Instant mode only: write directly to global_filter_rv on input change.
        # In batch mode, global filters are committed to global_filter_rv via Apply.
        #
        # The set of inputs to watch comes from `filter_input_ids(filter)`,
        # so compound filters (range, scoped, etc.) are handled in the same path.
        # bindEvent quotes its `...` so the lapply call is re-evaluated
        # in the reactive context; reading `input[[iid]]` inside that
        # call registers a dependency on each watched input.
        if (!batch_mode) {
          input_ids <- filter_input_ids(filter)
          shiny::observe({
            nav_rv <- session$userData$nav_rv
            if (is.null(nav_rv) || nav_rv() != page_id) {
              return()
            }
            rv <- session$userData$global_filter_rv
            if (is.null(rv)) {
              return()
            }
            val <- read_filter_input(input, filter)
            # filter_range_val_cleared() catches a cleared range/date box.
            # Write NULL here rather than a bare return(), so a stale
            # spec from before the box was cleared does not stay applied.
            if (filter_range_val_cleared(filter, val)) {
              rv[[fid]] <- NULL
              return()
            }
            rv[[fid]] <- build_filter_spec(filter, val)
          }) |> shiny::bindEvent(
            lapply(input_ids, function(iid) input[[iid]]),
            ignoreInit = TRUE
          )
        }

        # Restore this page's input from committed global_filter_rv on nav.
        # Also sync staged_rv in batch mode so unapplied changes are discarded.
        shiny::observeEvent(
          session$userData$nav_rv(),
          {
            if (session$userData$nav_rv() != page_id) {
              return()
            }
            rv <- session$userData$global_filter_rv
            if (is.null(rv)) {
              return()
            }
            current_spec <- shiny::isolate(rv[[fid]])
            current_val <- spec_to_input_value(current_spec, filter)
            reset_single_filter(session, filter, current_val)
            if (batch_mode) {
              staged_rv[[fid]] <- current_spec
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
      # Resets the given filters to their defaults, clearing staged values in
      # batch mode and the shared store for any global filter among them.
      # Shared by "Reset all" (all filters) and each group's own "Reset"
      # button (only that group's filters), so the two stay in lockstep.
      reset_items <- function(items) {
        page_ids <- vapply(page_filter_items, `[[`, character(1), "id")
        global_ids <- vapply(global_filter_items, `[[`, character(1), "id")
        rv <- session$userData$global_filter_rv
        for (f in items) {
          reset_single_filter(session, f)
          if (isTRUE(f$optional) && f$id %in% page_ids) {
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
          if (f$id %in% global_ids && !is.null(rv)) rv[[f$id]] <- NULL
          session$sendCustomMessage("phs_filter_single_active", list(
            btn_filter_id = ns(f$id),
            active        = FALSE
          ))
        }
      }

      shiny::observeEvent(input[["do_reset"]],
        {
          reset_items(filter_items)
          session$sendCustomMessage("phs_filter_reset_done", list(
            group_id     = ns("filter_reset_group"),
            announcer_id = ns("filter_announcer")
          ))
        },
        ignoreNULL = TRUE
      )

      shiny::observeEvent(input[["reset_group"]],
        {
          key <- input[["reset_group"]]
          # The browser sends the key, so it is checked against the groups
          # this panel actually has.
          if (!is.character(key) || length(key) != 1L || !key %in% names(group_items)) {
            return()
          }
          reset_items(group_items[[key]])
          session$sendCustomMessage("phs_filter_announce", list(
            announcer_id = ns("filter_announcer"),
            text = "Filters in this group have been reset to their defaults."
          ))
        },
        ignoreNULL = TRUE,
        ignoreInit = TRUE
      )

      # Per-filter Clear button + Reset button visibility, both overall and
      # per group, so a group's own "Reset" only shows while that group
      # holds an active filter.
      #
      # Both buttons gate on `filter_value_equals_default(f, val)`
      shiny::observe({
        page_ids <- vapply(page_filter_items, `[[`, character(1), "id")
        clearable <- vapply(filter_items, function(f) {
          if (isTRUE(f$optional) && f$id %in% page_ids && !isTRUE(added_rv[[f$id]])) {
            return(FALSE)
          }
          val <- read_filter_input(input, f)
          at_default <- tryCatch(filter_value_equals_default(f, val),
            error = function(e) FALSE
          )
          session$sendCustomMessage("phs_filter_single_active", list(
            btn_filter_id = ns(f$id),
            active        = !at_default
          ))
          !at_default
        }, logical(1))
        names(clearable) <- vapply(filter_items, `[[`, character(1), "id")

        session$sendCustomMessage("phs_filter_reset_visibility", list(
          group_id = ns("filter_reset_group"),
          show     = any(clearable)
        ))
        for (key in names(group_items)) {
          ids <- vapply(group_items[[key]], `[[`, character(1), "id")
          session$sendCustomMessage("phs_filter_group_reset_visibility", list(
            btn_id = ns(paste0("reset_group_", key)),
            show   = any(clearable[ids])
          ))
        }
      })

      shiny::observeEvent(input[["clear_filter"]],
        {
          fid <- input[["clear_filter"]]
          if (is.null(fid) || fid == "") {
            return()
          }
          matched <- Filter(function(f) f$id == fid, filter_items)
          if (length(matched) == 0) {
            return()
          }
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
        },
        ignoreNULL = TRUE,
        ignoreInit = TRUE
      )
    }

    # -- Optional filter: toggle via "Edit filters" panel ----------------------
    optional_page_ids <- vapply(optional_page_items, `[[`, character(1), "id")
    shiny::observeEvent(input[["edit_filter"]],
      {
        evt <- input[["edit_filter"]]
        fid <- evt$id
        action <- evt$action
        if (is.null(fid) || fid == "" || !fid %in% optional_page_ids) {
          return()
        }

        if (identical(action, "add")) {
          added_rv[[fid]] <- TRUE
          session$sendCustomMessage("phs_edit_filter_state", list(
            row_id = ns(paste0("edit_filter_row_", fid)),
            active = TRUE
          ))
        } else {
          added_rv[[fid]] <- FALSE
          reset_single_filter(
            session,
            Filter(function(f) f$id == fid, optional_page_items)[[1]]
          )
          if (batch_mode) staged_rv[[fid]] <- NULL
          session$sendCustomMessage("phs_edit_filter_state", list(
            row_id = ns(paste0("edit_filter_row_", fid)),
            active = FALSE
          ))
        }
      },
      ignoreNULL = TRUE,
      ignoreInit = TRUE
    )

    # -- ARIA live announcer ----------------------------------------------------
    shiny::observe({
      parts <- character(0)
      for (f in filter_items) {
        if (isTRUE(f$optional) &&
          f$id %in% vapply(page_filter_items, `[[`, character(1), "id") &&
          !isTRUE(added_rv[[f$id]])) {
          next
        }
        val <- read_filter_input(input, f)
        # Surface the failure via warning() so app producers see it during testing
        # rather than silently announcing "No filters active".
        spec <- tryCatch(
          build_filter_spec(f, val),
          error = function(e) {
            warning(sprintf(
              "phs_filter_announce: build_filter_spec failed for '%s': %s",
              f$id, conditionMessage(e)
            ), call. = FALSE)
            NULL
          }
        )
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
      msg <- if (length(parts) == 0) {
        "No filters active"
      } else {
        paste("Filtered by:", paste(parts, collapse = "; "))
      }
      session$sendCustomMessage("phs_filter_announce", list(
        announcer_id = ns("filter_announcer"),
        text         = msg
      ))
    })
  }

  materialised(ui, server)
}
