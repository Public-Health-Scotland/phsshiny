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
materialise.phs_dashboard <- function(x, ns = shiny::NS(NULL),
                                      context = list(), ...) {
  page_id <- x$id %||% generate_nav_id(
    x$title,
    parent = context$parent_id
  )
  # generate_route_path() is defined in R/utils_id.R; lintr can't resolve
  # internal cross-file references, hence the nolint below.
  route <- x$route %||% x$id %||% generate_route_path( # nolint: object_usage_linter.
    x$title,
    parent = context$parent_route
  )
  page_ns <- shiny::NS(page_id)

  controls_bundle <- resolve_page_controls(x, page_id, page_ns, context)
  effective_controls <- controls_bundle$effective_controls
  filter_panel_result <- controls_bundle$filter_panel_result
  filter_descriptors <- controls_bundle$filter_descriptors

  # Materialise children. Narrows the parent context - see the equivalent
  # block in materialise.phs_page for why this must not be a fresh list.
  children_results <- lapply(seq_along(x$children), function(i) {
    child_context <- utils::modifyList(context, list(
      page_index           = context$page_index %||% 1L,
      section_index        = i,
      item_index           = 1L,
      has_filters          = !is.null(effective_controls),
      page_id              = page_id,
      filter_descriptors   = filter_descriptors,
      on_dashboard_grid    = TRUE,
      compact_charts       = isTRUE(x$compact_charts)
    ))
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

  materialised(
    ui      = page_ui,
    server  = compose_servers(all_servers),
    page_id = page_id,
    route   = route
  )
}
