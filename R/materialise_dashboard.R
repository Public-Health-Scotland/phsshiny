# materialise_dashboard.R - phs_dashboard materialise method
#
# A dashboard renders as a bslib::nav_panel sibling of phs_page panels - it
# slots into the same navbar and uses the same header chrome - but wraps
# its sections in a 12-column CSS grid so each section can place itself by
# `width`. Sections without an explicit width default to full width, which
# makes a no-width dashboard visually equivalent to a vertical stack.
# Outside a dashboard, the section's `width` attribute is ignored.

# ==============================================================================
# phs_dashboard -> bslib::nav_panel
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_dashboard <- function(x, ns = shiny::NS(NULL),
                                      context = list(), ...) {
  page_id <- x$id %||% generate_nav_id(
    x$title, parent = context$parent_id
  )
  page_ns <- shiny::NS(page_id)

  # Same control panel descriptor as phs_page
  globals_declared <- !is.null(context$global_controls) &&
    length(context$global_controls) > 0

  effective_controls <- if (inherits(x$controls, "phs_control_panel")) {
    x$controls
  } else if (isFALSE(x$controls)) {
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

  # Materialise children
  children_results <- lapply(seq_along(x$children), function(i) {
    child_context <- list(
      page_index           = context$page_index %||% 1L,
      section_index        = i,
      item_index           = 1L,
      config               = context$config,
      has_about_data_page  = context$has_about_data_page,
      has_filters          = !is.null(effective_controls),
      page_id              = page_id,
      filter_descriptors   = filter_descriptors,
      on_dashboard_grid    = TRUE,
      compact_charts       = isTRUE(x$compact_charts)
    )
    materialise(x$children[[i]], ns = page_ns, context = child_context)
  })

  child_uis <- lapply(children_results, function(r) r$ui)

  icon_el <- if (!is.null(x$icon)) {
    bsicons::bs_icon(x$icon)
  } else {
    NULL
  }

  # Header: dashboards reuse the page-header to keep smooth navigation
  page_header_ui <- phs_page_header_internal(context, x)

  # Wrap children in the dashboard grid, default to full-width (12 columns)
  grid_ui <- htmltools::tags$div(
    class = "phs-dashboard__grid",
    role  = "presentation",
    !!!child_uis
  )

  main_children <- c(
    list(page_header_ui),
    if (!is.null(filter_panel_result)) list(filter_panel_result$ui) else list(),
    list(grid_ui)
  )

  main_content <- do.call(
    htmltools::tags$main,
    c(
      list(
        id    = paste0("main-content-", page_id),
        class = "phs-main-content phs-dashboard",
        role  = "main"
      ),
      main_children
    )
  )

  page_ui <- bslib::nav_panel(
    title = x$title,
    value = page_id,
    icon  = icon_el,
    main_content
  )

  all_servers <- children_results
  if (!is.null(filter_panel_result$server)) {
    all_servers <- c(list(list(server = filter_panel_result$server)), all_servers)
  }

  list(
    ui      = page_ui,
    server  = compose_servers(all_servers),
    page_id = page_id
  )
}
