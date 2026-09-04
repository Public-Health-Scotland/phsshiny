# materialise_components.R - leaf renderer materialise methods
#
# Component descriptors render a single self-contained widget. Two groups
# share this file because they both produce leaf UI (no descendant
# materialisation):
#
#   Data components - rendered by app producers inside phs_section() bodies.
#     They share filter-aware server scaffolding via
#     build_data_component_server() in utils_filters.R.
#
#       materialise.phs_kpi          numeric value with optional trend badge
#       materialise.phs_table        DT-rendered data frame with optional CSV
#       materialise.phs_chart        ggplot or plotly with optional data tab
#       materialise.phs_text         Markdown-rendered prose block
#
#   Control-panel children - rendered inside phs_control_panel() bodies.
#     Each filter materialiser registers a session$userData reactive under
#     the page- or component-scoped key built by make_filter_key().
#
#       materialise.phs_filter_select       checklist (.phs-tree-select)
#       materialise.phs_filter_range        connected min/max numeric inputs
#       materialise.phs_filter_range_date   start/end date inputs
#       materialise.phs_filter_custom       arbitrary filter logic + UI
#       materialise.phs_switch              segmented toggle (display mode)
#
# phs_table_output() / phs_render_table() (used below) are defined in
# R/utils_table.R; lintr can't resolve internal cross-file references,
# hence the nolint tags on those call sites.


# ==============================================================================
# phs_kpi -> flat KPI card
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_kpi <- function(x, ns = shiny::NS(NULL),
                                context = list(), ...) {
  # Determine if this is a static or data-driven KPI
  is_data_driven <- !is.null(x$data)

  # Component panel setup (only materialised for data-driven KPIs)
  kpi_id_for_panel <- generate_content_id(
    context$page_index %||% 1L,
    context$section_index,
    "kpi",
    context$item_index %||% 1L
  )
  component_id <- if (!is.null(x$controls) && is_data_driven) {
    paste0("comp_", kpi_id_for_panel)
  } else {
    NULL
  }
  context_comp <- if (!is.null(component_id)) {
    c(context, list(component_id = component_id))
  } else {
    context
  }
  panel_result <- if (!is.null(x$controls) && is_data_driven) {
    panel_ns <- shiny::NS(ns(kpi_id_for_panel))
    materialise(x$controls, ns = panel_ns, context = c(context, list(
      scope        = "component",
      component_id = component_id,
      page_id      = context$page_id
    )))
  } else {
    NULL
  }

  # Build trend indicator if present
  trend_ui <- NULL
  if (!is.null(x$trend)) {
    # Defensive: constructors validate trend_direction to a single
    # value or NULL, but coerce anything that isn't a scalar string
    # back through detect_trend_direction() so a corrupt descriptor
    # never reaches `switch()` with character(0).
    direction <- if (is.character(x$trend_direction) &&
                       length(x$trend_direction) == 1L &&
                       !is.na(x$trend_direction)) {
      x$trend_direction
    } else {
      detect_trend_direction(x$trend)
    }

    trend_class <- switch(direction,
      up = "phs-trend-positive",
      down = "phs-trend-negative",
      "phs-trend-neutral"
    )

    trend_icon <- switch(direction,
      up = bsicons::bs_icon("arrow-up"),
      down = bsicons::bs_icon("arrow-down"),
      bsicons::bs_icon("arrow-right")
    )

    trend_ui <- htmltools::tags$div(
      class = paste("phs-trend-badge", trend_class),
      trend_icon,
      x$trend
    )
  }

  # Build subtitle
  subtitle_ui <- if (!is.null(x$subtitle)) {
    htmltools::tags$div(class = "phs-kpi-subtitle", x$subtitle)
  } else {
    NULL
  }

  # Build KPI card UI
  if (is_data_driven) {
    # For data-driven KPIs, use a reactive output
    # Reuse the ID computed earlier for the panel setup
    kpi_id <- kpi_id_for_panel
    namespaced_id <- ns(kpi_id)

    # Build flat KPI card with reactive value output.
    # If an inline panel is present, wrap both the panel and the KPI tile
    # so the panel sits directly above the tile without affecting layout width.
    kpi_card <- htmltools::tags$div(
      class = "phs-kpi-card",
      role = "group",
      `aria-label` = paste("KPI:", x$title),
      htmltools::tags$div(class = "phs-kpi-label", x$title),
      htmltools::tags$div(
        class = "phs-kpi-row",
        htmltools::tags$div(
          class = "phs-kpi-value",
          shiny::textOutput(namespaced_id, inline = TRUE)
        ),
        trend_ui
      ),
      subtitle_ui
    )

    ui <- if (!is.null(panel_result)) {
      htmltools::tags$div(
        class = "phs-kpi-with-panel",
        panel_result$ui,
        kpi_card
      )
    } else {
      kpi_card
    }

    # Server: scaffolding (page_id stash, panel module, filtered-data reactive) is delegated
    # to build_data_component_server; this callback only owns the KPI-specific
    # aggregation + format step.
    server_func <- build_data_component_server(
      x = x,
      component_id = kpi_id,
      context_comp = context_comp,
      panel_result = panel_result,
      caption_id = NULL, # KPIs don't render a filter caption
      render_body = function(input, output, session, get_data, set_page_ctx) {
        output[[kpi_id]] <- shiny::renderText({
          set_page_ctx() # resolves get_switch_value() to this KPI's page
          df <- get_data()
          if (!x$column %in% names(df)) {
            return("\u2014") # em dash for missing column
          }
          col_data <- df[[x$column]]
          value <- tryCatch(
            switch(x$agg,
              sum   = sum(col_data, na.rm = TRUE),
              mean  = mean(col_data, na.rm = TRUE),
              count = length(col_data),
              max   = max(col_data, na.rm = TRUE),
              min   = min(col_data, na.rm = TRUE),
              NA # unknown aggregation
            ),
            error = function(e) {
              warning(
                sprintf("KPI '%s' computation failed: %s", x$title, e$message),
                call. = FALSE
              )
              NA
            }
          )
          format_kpi_value(value, x$format)
        })
      }
    )

    list(ui = ui, server = server_func)
  } else {
    # Static KPI (backward compatible)
    ui <- htmltools::tags$div(
      class = "phs-kpi-card",
      role = "group",
      `aria-label` = paste("KPI:", x$title),
      htmltools::tags$div(class = "phs-kpi-label", x$title),
      htmltools::tags$div(
        class = "phs-kpi-row",
        htmltools::tags$div(class = "phs-kpi-value", x$value),
        trend_ui
      ),
      subtitle_ui
    )

    list(ui = ui, server = NULL)
  }
}


# ==============================================================================
# phs_table -> DT::datatable in bslib::card
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_table <- function(x, ns = shiny::NS(NULL),
                                  context = list(), ...) {
  table_id <- generate_content_id(
    context$page_index %||% 1L,
    context$section_index,
    "table",
    context$item_index %||% 1L
  )

  namespaced_id <- ns(table_id)

  # Component panel: materialise inline controls that scope to this table only.
  # Filters use {component_id}_filter_* keys (isolated from page filters).
  # Switches use {page_id}_switch_* keys (page-scoped so get_switch_value() works).
  component_id <- if (!is.null(x$controls)) paste0("comp_", table_id) else NULL
  context_comp <- if (!is.null(component_id)) {
    c(context, list(component_id = component_id))
  } else {
    context
  }
  panel_result <- if (!is.null(x$controls)) {
    panel_ns <- shiny::NS(ns(table_id)) # Composed namespace: page + table
    materialise(x$controls, ns = panel_ns, context = c(context, list(
      scope        = "component",
      component_id = component_id,
      page_id      = context$page_id
    )))
  } else {
    NULL
  }

  # Table card structure (top to bottom):
  #   1. HEADER          - caption + subtitle on the left, optional CSV
  #                        download button right-aligned. Mirrors the
  #                        chart card's "title-left, action-right" header.
  #   2. FILTER PANEL    - rendered as its own card_header slot when the
  #                        table has component-scoped controls.
  #   3. FILTER CAPTION  - "Filtered by: ..." reactive caption row;
  #                        empty (zero height) when no filters active.
  #   4. BODY            - the DT output.
  #   5. FOOTER          - source/metadata caption left, "About this
  #                        data" link right (when the app has an about-
  #                        data page). Omitted entirely when neither
  #                        is available.

  has_table_title <- !is.null(x$caption) || !is.null(x$subtitle)
  has_filters <- !is.null(panel_result)
  has_download <- isTRUE(x$download)
  title_el <- if (!is.null(x$caption)) {
    htmltools::tags$div(class = "phs-table-title", x$caption)
  }
  subtitle_el <- if (!is.null(x$subtitle)) {
    htmltools::tags$div(class = "phs-table-subtitle", x$subtitle)
  }
  text_block <- htmltools::tags$div(
    class = "phs-table-header__text",
    title_el,
    subtitle_el
  )

  # Download button in the header
  download_button <- if (has_download) {
    htmltools::tags$div(
      class = "phs-table-header__actions",
      build_download_button(
        paste0(namespaced_id, "_download"),
        label = "Download CSV", icon_name = "download"
      )
    )
  }

  # Header renders whenever there's a title OR a download to show
  card_header_content <- if (has_table_title || has_download) {
    bslib::card_header(
      class = "phs-table-header",
      htmltools::tags$div(
        class = "phs-table-header__row",
        text_block, # NULL-safe: empty div if no title (rare)
        download_button # NULL when download = FALSE
      )
    )
  }

  # Footer right slot ("About this data" link)
  about_data_link <- if (!is.null(x$metadata) && length(x$metadata) > 0L &&
                           isTRUE(context$has_about_data_page)) {
    phs_internal_link("About this data", PAGE_ID_DATA,
      class = "phs-table-footer__about-link"
    )
  }

  # Filter caption output - rendered reactively so it updates with filter state
  caption_id <- paste0(table_id, "_caption")
  caption_ui <- shiny::uiOutput(
    ns(caption_id),
    class = "phs-table-caption-slot"
  )

  # Footer: source / metadata caption on the left, optional "About this
  # data" link on the right
  metadata_footer <- build_metadata_footer(x$metadata)
  card_footer <- if (!is.null(metadata_footer) || !is.null(about_data_link)) {
    bslib::card_footer(
      class = "phs-table-footer",
      htmltools::tags$div(
        class = "phs-table-footer__row",
        htmltools::tags$div(
          class = "phs-table-footer__metadata",
          metadata_footer # NULL is dropped by htmltools, leaving an empty slot
        ),
        if (!is.null(about_data_link)) {
          htmltools::tags$div(
            class = "phs-table-footer__link",
            about_data_link
          )
        }
      )
    )
  }

  card_ui <- htmltools::div(
    class = "phs-table-container",
    phs_card_internal(
      variant = "table",
      full_screen = FALSE,
      fill = FALSE,
      height = NULL,
      card_header_content, # title
      if (has_filters) { # control panel
        bslib::card_header(
          class = "phs-table-filter-panel p-0",
          panel_result$ui
        )
      },
      bslib::card_header(
        class = "phs-table-filter-caption p-0",
        caption_ui
      ), # "Filtered by:"
      bslib::card_body(
        class = "p-0",
        fillable = FALSE,
        # phs_table_output() is defined in R/utils_table.R; lintr can't
        # resolve internal cross-file references, hence the nolint below.
        htmltools::div(
          class = "phs-table-body",
          phs_table_output(namespaced_id) # nolint: object_usage_linter.
        )
      ),
      card_footer # metadata
    )
  )

  # Server: scaffolding (page_id stash, panel module, filtered-data
  # reactive, filter caption) is delegated to build_data_component_server;
  # this callback owns the DT-specific render plus the optional CSV
  # download handler.
  server_func <- build_data_component_server(
    x = x,
    component_id = table_id,
    context_comp = context_comp,
    panel_result = panel_result,
    caption_id = caption_id,
    render_body = function(input, output, session, get_data, set_page_ctx) {
      # Rendered through the table-engine seam. Defaults to client-side
      # (x$server is FALSE unless explicitly opted in) so the table works
      # behind the Workbench / Connect proxy - see R/utils_table.R.
      phs_render_table( # nolint: object_usage_linter.
        output = output,
        id = table_id,
        data_fn = get_data,
        options_fn = function(data) {
          build_dt_options(data, x$page_length, x$searchable)
        },
        server = x$server,
        escape = FALSE,
        set_ctx = set_page_ctx # resolves get_switch_value() to this page
      )

      # CSV export: only registered when download = TRUE on the descriptor.
      if (isTRUE(x$download)) {
        output[[paste0(table_id, "_download")]] <- shiny::downloadHandler(
          filename = function() {
            fname <- if (!is.null(x$caption)) {
              # Sanitise: drop any character that isn't a safe filename token.
              gsub("[^A-Za-z0-9_-]", "_", x$caption)
            } else {
              "data"
            }
            paste0(fname, "_", format(Sys.Date(), "%Y%m%d"), ".csv")
          },
          content = function(file) {
            utils::write.csv(get_data(), file, row.names = FALSE)
          }
        )
      }
    }
  )

  list(ui = card_ui, server = server_func)
}


# ==============================================================================
# phs_chart -> plotOutput / plotlyOutput in bslib::card
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_chart <- function(x, ns = shiny::NS(NULL),
                                  context = list(), ...) {
  chart_id <- generate_content_id(
    context$page_index %||% 1L,
    context$section_index,
    "chart",
    context$item_index %||% 1L
  )

  namespaced_id <- ns(chart_id)

  # Component panel setup (same pattern as phs_table)
  component_id <- if (!is.null(x$controls)) paste0("comp_", chart_id) else NULL
  context_comp <- if (!is.null(component_id)) {
    c(context, list(component_id = component_id))
  } else {
    context
  }
  panel_result <- if (!is.null(x$controls)) {
    panel_ns <- shiny::NS(ns(chart_id))
    materialise(x$controls, ns = panel_ns, context = c(context, list(
      scope        = "component",
      component_id = component_id,
      page_id      = context$page_id
    )))
  } else {
    NULL
  }

  # Build the output element based on type
  if (x$type == "plotly") {
    if (!requireNamespace("plotly", quietly = TRUE)) {
      stop(
        paste0(
          "Package 'plotly' is required for phs_chart(type = 'plotly'). ",
          "Install it with: install.packages('plotly')"
        ),
        call. = FALSE
      )
    }
    output_el <- plotly::plotlyOutput(namespaced_id, height = x$height)
  } else {
    output_el <- shiny::plotOutput(namespaced_id, height = x$height)
  }

  # Three rows of chart-card chrome, each with one job:
  #
  #   1. HEADER  - identity (title + subtitle) on the left, chart-level
  #                control panel filters on the right.
  #   2. ACTIONS - Chart/Data tabs on the left (tabbed charts only),
  #                download button(s) on the right.
  #   3. BODY    - the chart output (or Chart/Data tab panes when tabbed).
  #   4. FOOTER  - metadata.

  has_title <- !is.null(x$title) || !is.null(x$subtitle)
  is_tabbed <- !is.null(x$data) && isTRUE(x$show_data_tab)
  has_filters <- !is.null(panel_result)
  title_el <- if (!is.null(x$title)) {
    htmltools::tags$div(class = "phs-chart-title", x$title)
  }
  subtitle_el <- if (!is.null(x$subtitle)) {
    htmltools::tags$div(class = "phs-chart-subtitle", x$subtitle)
  }
  text_block <- htmltools::tags$div(
    class = "phs-chart-header__text",
    title_el,
    subtitle_el
  )

  # Per-chart `collapsible_controls`
  collapsible <- if (!is.null(x$collapsible_controls)) {
    isTRUE(x$collapsible_controls)
  } else {
    isTRUE(context$compact_charts)
  }

  # Stable IDs for the ARIA disclosure pattern
  controls_panel_id <- paste0(namespaced_id, "_controls_panel")
  controls_trigger_id <- paste0(namespaced_id, "_controls_trigger")

  # Header - title and "Controls" trigger button
  has_collapsible_content <- collapsible &&
    (has_filters || is_tabbed || isTRUE(x$download))
  controls_trigger <- if (has_collapsible_content) {
    htmltools::tags$button(
      type = "button",
      id = controls_trigger_id,
      class = "phs-chart-controls-trigger btn btn-outline-primary",
      `aria-expanded` = "false",
      `aria-controls` = controls_panel_id,
      htmltools::tags$span(
        class = "phs-chart-controls-trigger__label",
        "Controls"
      ),
      htmltools::tags$span(
        class         = "phs-chart-controls-trigger__chevron",
        `aria-hidden` = "true",
        bsicons::bs_icon("chevron-down")
      )
    )
  }

  card_header_content <- if (has_title || !is.null(controls_trigger)) {
    bslib::card_header(
      class = "phs-chart-header",
      htmltools::tags$div(
        class = "phs-chart-header__row",
        text_block,
        controls_trigger # NULL when not collapsible; flex layout drops it
      )
    )
  }

  # Build the Chart/Data tabs
  tab_chart_id <- paste0(namespaced_id, "_tab_chart")
  tab_data_id <- paste0(namespaced_id, "_tab_data")
  tab_nav <- if (is_tabbed) {
    htmltools::tags$ul(
      class = "nav nav-tabs phs-chart-nav-tabs",
      role = "tablist",
      htmltools::tags$li(
        class = "nav-item", role = "presentation",
        htmltools::tags$button(
          class            = "nav-link active",
          type             = "button",
          role             = "tab",
          `data-bs-toggle` = "tab",
          `data-bs-target` = paste0("#", tab_chart_id),
          id               = paste0(tab_chart_id, "_btn"),
          `aria-controls`  = tab_chart_id,
          `aria-selected`  = "true",
          "Chart"
        )
      ),
      htmltools::tags$li(
        class = "nav-item", role = "presentation",
        htmltools::tags$button(
          class            = "nav-link",
          type             = "button",
          role             = "tab",
          `data-bs-toggle` = "tab",
          `data-bs-target` = paste0("#", tab_data_id),
          id               = paste0(tab_data_id, "_btn"),
          `aria-controls`  = tab_data_id,
          `aria-selected`  = "false",
          "Data"
        )
      )
    )
  }

  # Build the download buttons
  download_buttons <- if (isTRUE(x$download)) {
    if (is_tabbed) {
      download_id_image <- paste0(namespaced_id, "_download")
      download_id_table <- paste0(namespaced_id, "_download_table")
      htmltools::tagList(
        htmltools::tags$div(
          id = paste0(namespaced_id, "_btn_image"),
          class = "phs-download-container",
          `data-phs-download-chart` = TRUE,
          build_download_button(download_id_image,
            label = "Export image", icon_name = "image"
          )
        ),
        htmltools::tags$div(
          id = paste0(namespaced_id, "_btn_table"),
          # `phs-hidden` is a one-line class that owns `display: none`.
          # Keeps the visibility decision class-based (toggleable via
          # `toggleClass` in `phs-tab-download.js`) rather than inline.
          class = "phs-download-container phs-hidden",
          `data-phs-download-data` = TRUE,
          build_download_button(download_id_table,
            label = "Download table", icon_name = "download"
          )
        )
      )
    } else {
      build_download_button(
        paste0(namespaced_id, "_download"),
        label = "Export image", icon_name = "image"
      )
    }
  }

  # Filter caption output
  chart_caption_id <- paste0(chart_id, "_caption")
  chart_caption_ui <- shiny::uiOutput(
    ns(chart_caption_id),
    class = "phs-chart-caption-slot"
  )

  # Action row: tabs (left) + download (right)
  actions_ui <- if (is_tabbed || isTRUE(x$download)) {
    htmltools::tags$div(
      class = "phs-chart-actions",
      htmltools::tags$div(
        class = "phs-chart-actions__row",
        # Left slot - tabs or empty spacer for right-alignment
        if (is_tabbed) tab_nav else htmltools::tags$div(class = "phs-chart-actions__spacer"),
        # Right slot - download buttons (may be NULL)
        if (!is.null(download_buttons)) {
          htmltools::tags$div(
            class = "phs-chart-actions__downloads",
            download_buttons
          )
        }
      )
    )
  }

  # Body content: tabbed pane structure or plain chart output
  body_content <- if (is_tabbed) {
    htmltools::tags$div(
      class = "tab-content phs-chart-tab-content",
      htmltools::tags$div(
        class             = "tab-pane fade show active phs-chart-body",
        id                = tab_chart_id,
        role              = "tabpanel",
        `aria-labelledby` = paste0(tab_chart_id, "_btn"),
        output_el
      ),
      htmltools::tags$div(
        class = "tab-pane fade",
        id = tab_data_id,
        role = "tabpanel",
        `aria-labelledby` = paste0(tab_data_id, "_btn"),
        # `.phs-table-body` is the scroll boundary; wrapping the
        # data-tab DTOutput in it reuses the same wide-table containment
        # rules that `phs_table` relies on (see `_cards.scss`), so wide
        # data tables inside a chart card scroll internally instead of
        # pushing the whole page horizontally.
        htmltools::tags$div(
          class = "phs-table-body",
          phs_table_output(paste0(namespaced_id, "_data")) # nolint: object_usage_linter.
        )
      )
    )
  } else {
    htmltools::div(class = "phs-chart-output-wrapper", output_el)
  }

  # Footer - metadata
  metadata_footer <- build_metadata_footer(x$metadata)
  card_footer <- if (!is.null(metadata_footer)) {
    bslib::card_footer(class = "phs-chart-footer", metadata_footer)
  }

  # The ARIA disclosure panel
  build_controls_panel <- function() {
    inner <- htmltools::tagList()
    if (has_filters) {
      inner <- htmltools::tagAppendChild(
        inner,
        htmltools::tags$div(
          class = "phs-chart-controls-panel__filters",
          panel_result$ui
        )
      )
    }
    if (!is.null(actions_ui)) {
      inner <- htmltools::tagAppendChild(inner, actions_ui)
    }
    if (length(inner) == 0L) {
      return(NULL)
    }

    bslib::card_header(
      class = "phs-chart-controls-panel-slot p-0",
      htmltools::tags$div(
        id = controls_panel_id,
        class = "phs-chart-controls-panel",
        role = "region",
        `aria-labelledby` = controls_trigger_id,
        hidden = NA,
        inner
      )
    )
  }

  card_ui <- htmltools::div(
    class = "phs-chart-container",
    `data-phs-tab-download` = if (is_tabbed) TRUE,
    phs_card_internal(
      variant = "chart",
      full_screen = FALSE,
      fill = FALSE,
      height = NULL,
      # Visual flow top-to-bottom:
      #   title row (with Controls trigger right-aligned when collapsible)
      #   -> [collapsed: hidden ARIA panel | inline: filter panel slot]
      #   -> "filters applied" caption (always visible)
      #   -> [inline: actions row inside body | collapsed]
      #   -> chart content
      #   -> metadata footer
      #
      # The caption stays outside the collapsible panel for governance:
      # users must be able to see what the data is currently filtered by
      # even when the control widgets are hidden.
      card_header_content,
      if (collapsible) {
        build_controls_panel()
      } else if (has_filters) {
        # Inline rendering (default): filter panel as its own slot.
        bslib::card_header(
          class = "phs-chart-filter-panel p-0",
          panel_result$ui
        )
      },
      bslib::card_header(
        class = "phs-chart-filter-caption p-0",
        chart_caption_ui
      ), # "Filtered by:"
      bslib::card_body(
        class    = "p-0",
        fillable = FALSE,
        if (!collapsible) actions_ui,
        body_content
      ),
      card_footer
    )
  )

  # Server function
  # Server: scaffolding (page_id stash, panel module, filtered-data
  # reactive, filter caption) is delegated to build_data_component_server.
  # The render_body owns chart rendering + optional data-tab table +
  # optional PNG/CSV download handlers. get_data is NULL when x$data is
  # NULL (a chart with a self-contained render_func and no filter binding).
  render_func_has_data_param <- "data" %in% names(formals(x$render_func))

  server_func <- build_data_component_server(
    x = x,
    component_id = chart_id,
    context_comp = context_comp,
    panel_result = panel_result,
    caption_id = chart_caption_id,
    render_body = function(input, output, session, get_data, set_page_ctx) {
      # Helper: invoke render_func with filtered data when possible. We pass
      # data only when both (a) get_data is wired and (b) render_func has a
      # `data` parameter - checking by name prevents silently feeding a
      # dataframe to functions that accept varargs or unrelated args.
      call_render <- function() {
        if (!is.null(get_data) && render_func_has_data_param) {
          x$render_func(get_data())
        } else {
          x$render_func()
        }
      }

      # Validation block reused by both renderers.
      validate_data <- function() {
        if (!is.null(get_data) && render_func_has_data_param) {
          phs_require_data(get_data())
        }
      }

      if (x$type == "plotly") {
        output[[chart_id]] <- plotly::renderPlotly({
          set_page_ctx() # resolves get_switch_value() to this chart's page
          validate_data()
          call_render()
        })
      } else {
        output[[chart_id]] <- shiny::renderPlot(
          {
            set_page_ctx() # resolves get_switch_value() to this chart's page
            validate_data()
            call_render()
          },
          alt = x$alt_text %||% ""
        )
      }

      # Data tab: shows the filtered data alongside the chart when show_data_tab = TRUE.
      if (!is.null(x$data) && isTRUE(x$show_data_tab)) {
        data_tab_id <- paste0(chart_id, "_data")
        phs_render_table( # nolint: object_usage_linter.
          output = output,
          id = data_tab_id,
          data_fn = get_data,
          options_fn = function(data) {
            build_dt_options(data, page_length = 10L)
          },
          server = FALSE,
          escape = TRUE, # data tab shows raw rows escape HTML
          suspend_when_hidden = FALSE,
          set_ctx = set_page_ctx
        )
      }

      # PNG download: re-runs render_func into a PNG device. Plotly takes
      # a different path because plotly objects are htmlwidgets, not base
      # graphics - webshot2 captures them when available; otherwise we
      # write a placeholder PNG explaining the missing dependency.
      if (isTRUE(x$download)) {
        output[[paste0(chart_id, "_download")]] <- shiny::downloadHandler(
          filename = function() {
            fname <- if (!is.null(x$title)) {
              gsub("[^A-Za-z0-9_-]", "_", x$title)
            } else {
              "chart"
            }
            paste0(fname, "_", format(Sys.Date(), "%Y%m%d"), ".png")
          },
          content = function(file) {
            set_page_ctx() # call_render() may invoke get_switch_value()
            if (x$type == "plotly") {
              if (requireNamespace("webshot2", quietly = TRUE)) {
                tryCatch(
                  {
                    temp_html <- tempfile(fileext = ".html")
                    htmlwidgets::saveWidget(call_render(), temp_html)
                    webshot2::webshot(temp_html, file,
                      vwidth = 1200, vheight = 600
                    )
                    unlink(temp_html)
                  },
                  error = function(e) {
                    grDevices::png(file, width = 1200, height = 600, res = 96)
                    plot.new()
                    text(0.5, 0.5,
                      "Unable to export plotly chart.\nPlease use browser screenshot.",
                      cex = 1.2
                    )
                    grDevices::dev.off()
                  }
                )
              } else {
                grDevices::png(file, width = 1200, height = 600, res = 96)
                plot.new()
                text(0.5, 0.5,
                  "Install 'webshot2' package for plotly export.",
                  cex = 1.2
                )
                grDevices::dev.off()
              }
            } else {
              # Static plots: empty filter result becomes a "no data" PNG
              # so the user gets something rather than a broken download.
              if (!is.null(get_data) && render_func_has_data_param &&
                    nrow(get_data()) == 0) {
                grDevices::png(file,
                  width = 1200, height = 600, res = 96,
                  bg = "white"
                )
                graphics::plot.new()
                graphics::text(0.5, 0.5,
                  "No data matches the current filters.",
                  cex = 1.2
                )
                grDevices::dev.off()
                return(invisible(NULL))
              }

              grDevices::png(file,
                width = 1200, height = 600, res = 96,
                bg = "white"
              )
              tryCatch(
                {
                  result <- call_render()
                  # ggplot needs explicit print to commit to the device;
                  # base R draws as a side effect of the render call.
                  if (inherits(result, "ggplot")) {
                    print(result)
                  } else if (inherits(result, c("grob", "gTree"))) {
                    grid::grid.draw(result)
                  }
                },
                error = function(e) {
                  plot.new()
                  text(0.5, 0.5, paste("Error exporting chart:", e$message),
                    cex = 1.2
                  )
                }
              )
              grDevices::dev.off()
            }
          }
        )

        # CSV download for the data tab.
        if (!is.null(x$data) && isTRUE(x$show_data_tab)) {
          output[[paste0(chart_id, "_download_table")]] <- shiny::downloadHandler(
            filename = function() {
              fname <- if (!is.null(x$title)) {
                gsub("[^A-Za-z0-9_-]", "_", x$title)
              } else {
                "chart_data"
              }
              paste0(fname, "_", format(Sys.Date(), "%Y%m%d"), ".csv")
            },
            content = function(file) {
              utils::write.csv(get_data(), file, row.names = FALSE)
            }
          )
        }
      }
    }
  )

  # Attach tab-download dependency if tabbed chart has downloads
  if (!is.null(x$data) && isTRUE(x$show_data_tab) && isTRUE(x$download)) {
    card_ui <- htmltools::attachDependencies(
      card_ui,
      phs_tab_download_dependency(),
      append = TRUE
    )
  }

  # Attach the chart-controls disclosure for Controls dropdown
  if (has_collapsible_content) {
    card_ui <- htmltools::attachDependencies(
      card_ui,
      phs_chart_controls_dependency(),
      append = TRUE
    )
  }

  list(ui = card_ui, server = server_func)
}


# ==============================================================================
# phs_text -> rendered Markdown in div
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_text <- function(x, ns = shiny::NS(NULL),
                                 context = list(), ...) {
  render_text_block(x$content)
}

#' @rdname materialise
#' @keywords internal
materialise.phs_text_file <- function(x, ns = shiny::NS(NULL),
                                      context = list(), ...) {
  # A missing file renders a visible note and warns rather than stopping,
  # so one absent file does not take down every other page of the app.
  if (!file.exists(x$path)) {
    warning(
      sprintf("Markdown file not found: %s", x$path),
      call. = FALSE
    )
    return(render_text_block(paste("*File not found:", x$path, "*")))
  }

  render_text_block(paste(readLines(x$path, warn = FALSE), collapse = "\n"))
}

#' Render Markdown into a styled text block
#'
#' Shared by the inline and file forms of a text block so both render
#' through the same container and the same Markdown settings.
#'
#' @param md Character. Markdown text.
#'
#' @return \code{list(ui, server)}, the shape every materialise method
#'   returns.
#'
#' @keywords internal
#' @noRd
render_text_block <- function(md) {
  rendered_html <- markdown::markdownToHTML(
    text = md,
    fragment.only = TRUE
  )

  ui <- htmltools::tags$div(
    class = "phs-text-block",
    htmltools::HTML(rendered_html)
  )

  list(ui = ui, server = NULL)
}


# ==============================================================================
# Individual filter materialise methods
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_filter_select <- function(x, ns = shiny::NS(NULL),
                                          context = list(), ...) {
  # Delegate to the shared tree-select builder so filter and form
  # rendering stay in lockstep and anything build_tree_select_inner()
  # reads off the descriptor (search, expand_level, max_select,
  # max_select_counter, placeholder, all_option) lands here.
  # See `R/utils_inputs.R::build_tree_select_inner()`.
  label_id <- ns(paste0(x$id, "_label"))
  tree_select_ui <- build_tree_select_inner(x, ns, label_id)

  ui <- htmltools::tags$div(
    class = "shiny-input-container",
    htmltools::tags$label(
      id    = label_id,
      class = "control-label",
      `for` = ns(x$id),
      x$label
    ),
    tree_select_ui
  )

  fkey <- make_filter_key(x$id, context)

  server <- function(input, output, session) {
    # The "no filter" is filter_is_no_filter() which returns TRUE for
    # a NULL / empty value, so the spec correctly resolves to NULL even
    # when no leaves are checked.
    session$userData[[fkey]] <- shiny::reactive({
      build_filter_spec(x, input[[x$id]])
    })
    phs_register_slot(
      fkey,
      type       = "flat",
      scope      = .infer_slot_scope(fkey, context),
      default    = x$selected,
      input_id   = ns(x$id),
      input_type = "tree-select",
      session    = session
    )
  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
materialise.phs_filter_select_scoped <- function(x, ns = shiny::NS(NULL),
                                                 context = list(), ...) {
  # The compound is wrapped in a <fieldset> with a <legend>, so the
  # outer label is provided by the legend itself.
  label_id <- ns(paste0(x$id, "_legend"))
  ui <- htmltools::tags$div(
    class = "shiny-input-container",
    build_scoped_select_inner(x, ns, label_id)
  )

  fkey <- make_filter_key(x$id, context)
  level_id <- paste0(x$id, "_level")
  value_id <- paste0(x$id, "_value")
  value_slot <- paste0(x$id, "_value_slot")
  live_id <- paste0(x$id, "_live")

  server <- function(input, output, session) {
    # Combine the (level, value) sub-inputs into a single scoped slot value.
    session$userData[[fkey]] <- shiny::reactive({
      lvl <- input[[level_id]]
      raw_value <- input[[value_id]]
      lvl_scalar <- if (length(lvl) == 0L) "" else as.character(lvl[[1L]])
      if (!nzchar(lvl_scalar)) lvl_scalar <- x$selected_level
      sel_value <- if (length(raw_value) == 0L) {
        NULL
      } else if (length(raw_value) == 1L &&
        (identical(as.character(raw_value[[1L]]), "") ||
          identical(
            as.character(raw_value[[1L]]),
            as.character(x$all_label)
          ))) {
        NULL # aggregate (`All ...`) maps to no-filter
      } else {
        as.character(raw_value)
      }
      build_filter_spec(x, list(level = lvl_scalar, value = sel_value))
    })

    phs_register_slot(
      fkey,
      type    = "scoped",
      scope   = .infer_slot_scope(fkey, context),
      default = list(level = x$selected_level, value = x$selected_value),
      session = session
    )

    # Re-render the value control whenever the level changes.
    # The level_choices map is pre-computed by the constructor for both
    # record-mode and lookup-mode, so this observer doesn't care which
    # shape the producer's data was in.
    shiny::observeEvent(input[[level_id]],
      {
        new_level_raw <- input[[level_id]]
        new_level <- if (length(new_level_raw) == 0L) "" else as.character(new_level_raw[[1L]])
        if (!nzchar(new_level)) {
          return()
        }
        new_values <- .scoped_values_at(x, new_level)
        value_set <- .scoped_value_choice_set(x, new_level)

        value_desc <- list(
          id          = value_id,
          label       = NULL,
          choices     = value_set$choices,
          selected    = value_set$selected,
          multiple    = x$multiple,
          all_option  = if (isTRUE(x$multiple)) x$all_label else NULL,
          search      = x$search,
          placeholder = NULL
        )

        # Swap the slot contents: remove the prior tree-select, insert the
        # new one, the slot div itself stays in place so its id /
        # aria-label / data-attributes remain stable.
        shiny::removeUI(
          selector  = paste0("#", ns(value_slot), " > .phs-tree-select"),
          immediate = TRUE
        )
        shiny::insertUI(
          selector  = paste0("#", ns(value_slot)),
          where     = "beforeEnd",
          ui        = build_tree_select_inner(value_desc, ns, label_id),
          immediate = TRUE
        )

        # Push a status message to the live region so screen-reader users
        # hear about the change. The level label is the level's own
        # display name in level_choices.
        session$sendCustomMessage("phs_scoped_select_live", list(
          live_id = ns(live_id),
          message = sprintf(
            "Showing %d %s value%s",
            length(new_values), new_level,
            if (length(new_values) == 1L) "" else "s"
          )
        ))
      },
      ignoreInit = TRUE
    )
  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
materialise.phs_filter_range <- function(x, ns = shiny::NS(NULL),
                                         context = list(), ...) {
  min_id <- paste0(x$id, "_min")
  max_id <- paste0(x$id, "_max")

  # Two numeric inputs with en-dash separator, styled to match dateRangeInput.
  # Valid bounds are shown inline in the label "(min - max)" so the input row
  # stays flush with adjacent inputs (no below-controls hint div needed).
  ui <- htmltools::tags$div(
    class = "phs-range-input",
    htmltools::tags$label(
      class = "control-label",
      `for` = ns(min_id),
      paste0(x$label, " (", x$min, "\u2013", x$max, ")")
    ),
    htmltools::tags$div(
      class = "phs-range-controls",
      shiny::numericInput(
        ns(min_id),
        label = NULL,
        value = x$value[1], min = x$min, max = x$max, step = x$step %||% 1
      ),
      htmltools::tags$span(class = "phs-range-sep", "\u2013"),
      shiny::numericInput(
        ns(max_id),
        label = NULL,
        value = x$value[2], min = x$min, max = x$max, step = x$step %||% 1
      )
    )
  )

  fkey <- make_filter_key(x$id, context)

  server <- function(input, output, session) {
    # Clamp max when min goes above it; clamp min when max goes below it.
    # ignoreInit = TRUE prevents corrections firing on load.
    shiny::observeEvent(input[[min_id]],
      {
        val_min <- input[[min_id]]
        val_max <- shiny::isolate(input[[max_id]])
        if (is.null(val_min) || is.na(val_min)) {
          return()
        }
        # Enforce lower bound
        if (val_min < x$min) {
          shiny::updateNumericInput(session, min_id, value = x$min)
          return()
        }
        # Clamp max when min exceeds it
        if (!is.null(val_max) && !is.na(val_max) && val_min > val_max) {
          shiny::updateNumericInput(session, max_id, value = val_min)
        }
      },
      ignoreNULL = TRUE,
      ignoreInit = TRUE
    )

    shiny::observeEvent(input[[max_id]],
      {
        val_max <- input[[max_id]]
        val_min <- shiny::isolate(input[[min_id]])
        if (is.null(val_max) || is.na(val_max)) {
          return()
        }
        # Enforce upper bound
        if (val_max > x$max) {
          shiny::updateNumericInput(session, max_id, value = x$max)
          return()
        }
        # Clamp min when max goes below it
        if (!is.null(val_min) && !is.na(val_min) && val_max < val_min) {
          shiny::updateNumericInput(session, min_id, value = val_max)
        }
      },
      ignoreNULL = TRUE,
      ignoreInit = TRUE
    )

    session$userData[[fkey]] <- shiny::reactive({
      val_min <- input[[min_id]]
      val_max <- input[[max_id]]
      if (is.null(val_min) || is.null(val_max) || is.na(val_min) || is.na(val_max)) {
        return(NULL)
      }
      build_filter_spec(x, c(val_min, val_max))
    })
    # Range filter has two numeric inputs rather than a single one, so we
    # don't expose input_id/input_type for the generic dispatcher; reset
    # paths go through reset_single_filter().
    phs_register_slot(
      fkey,
      type    = "range",
      scope   = .infer_slot_scope(fkey, context),
      default = c(x$min, x$max),
      session = session
    )
  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
materialise.phs_filter_range_date <- function(x, ns = shiny::NS(NULL),
                                              context = list(), ...) {
  ui <- shiny::dateRangeInput(
    inputId   = ns(x$id),
    label     = x$label,
    start     = x$value[1],
    end       = x$value[2],
    min       = x$start,
    max       = x$end,
    separator = "\u2013"
  )

  fkey <- make_filter_key(x$id, context)

  server <- function(input, output, session) {
    session$userData[[fkey]] <- shiny::reactive({
      build_filter_spec(x, input[[x$id]])
    })
    phs_register_slot(
      fkey,
      type       = "range",
      scope      = .infer_slot_scope(fkey, context),
      default    = c(x$start, x$end),
      input_id   = ns(x$id),
      input_type = "daterange",
      session    = session
    )
  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
materialise.phs_filter_custom <- function(x, ns = shiny::NS(NULL),
                                          context = list(), ...) {
  ui <- if (is.function(x$ui)) x$ui(ns) else x$ui

  fkey <- make_filter_key(x$id, context)

  # Reset behaviour - the default-value in reset_phs_filter_custom
  # auto-handles logical scalar / numeric / character scalar / character
  # vector. Anything else (Date, POSIXct, factor, list, S4 object) needs
  # an explicit reset_func to be reset correctly. Warning at materialise
  # time so the consumer notices their filter won't be reset.
  if (is.null(x$reset_func) &&
        !custom_filter_default_is_auto_handled(x$default_value)) {
    warning(
      sprintf(
        paste0(
          "phs_filter_custom('%s'): default_value is of type '%s' which the ",
          "reset heuristic doesn't auto-handle. Pressing Clear / Reset will ",
          "be a no-op for this filter. Supply `reset_func = function(session, ",
          "value) { ... }` calling the appropriate Shiny update*Input() to ",
          "fix this."
        ),
        x$id, paste(class(x$default_value), collapse = "/")
      ),
      call. = FALSE
    )
  }

  server <- function(input, output, session) {
    session$userData[[fkey]] <- shiny::reactive({
      build_filter_spec(x, input[[x$id]])
    })
    # Custom slot: the descriptor owns the UI shape and reset semantics
    # (see x$reset_func / custom_filter_default_is_auto_handled), so no
    # generic input dispatcher is registered here.
    phs_register_slot(
      fkey,
      type    = "custom",
      scope   = .infer_slot_scope(fkey, context),
      default = x$default_value,
      session = session
    )
  }

  list(ui = ui, server = server)
}


# ==============================================================================
# materialise.phs_switch - segmented button-group control
# ==============================================================================

#' @rdname materialise
#' @keywords internal
materialise.phs_switch <- function(x, ns = shiny::NS(NULL),
                                   context = list(), ...) {
  switch_key <- paste0(
    context$switch_prefix %||% paste0(context$page_id %||% "global", "_switch_"),
    x$id
  )

  choice_labels <- if (!is.null(names(x$choices))) names(x$choices) else x$choices
  choice_values <- if (!is.null(names(x$choices))) unname(x$choices) else x$choices

  # Build Bootstrap 5 btn-check segmented control.
  # The outer div carries the phs-switch-control class so JS can manage the
  # active state (input:checked is inside its own label - CSS can't style the
  # parent label from a child :checked, so JS adds .phs-switch-active).
  btn_items <- lapply(seq_along(choice_values), function(i) {
    val <- choice_values[[i]]
    lab <- choice_labels[[i]]
    input_id <- ns(paste0(x$id, "_opt_", i))
    is_sel <- identical(val, x$selected)
    htmltools::tagList(
      htmltools::tags$input(
        type = "radio",
        class = "btn-check",
        name = ns(x$id),
        id = input_id,
        value = val,
        autocomplete = "off",
        `data-phs-switch-input` = ns(x$id),
        checked = if (is_sel) "" else NULL
      ),
      htmltools::tags$label(
        class = paste(
          "btn btn-outline-secondary phs-switch-option",
          if (is_sel) "phs-switch-active" else ""
        ),
        `for` = input_id,
        lab
      )
    )
  })

  ui <- htmltools::tags$div(
    class = "phs-switch-control",
    htmltools::tags$label(
      class = "form-label phs-switch-label",
      `for` = ns(x$id),
      x$label
    ),
    htmltools::tags$div(
      class = "btn-group btn-group-sm phs-switch-group",
      role = "group",
      `aria-label` = x$label,
      `data-phs-switch` = ns(x$id),
      btn_items
    )
  )

  server <- function(input, output, session) {
    # Register a reactive in session$userData so render functions can
    # read the current switch value via get_switch_value(id).
    # The JS handler in phs-filter-panel.js fires
    #   Shiny.setInputValue("{ns(x$id)}", value, {priority: "event"})
    # when a btn-check radio changes.  Inside moduleServer(page_id, ...),
    # input[[x$id]] (bare) maps to the full HTML id ns(x$id), so they match.
    session$userData[[switch_key]] <- shiny::reactive({
      input[[x$id]] %||% x$selected
    })
    # Switches read from a JS-driven Shiny.setInputValue binding (see
    # phs-control-panel.js), so the generic update dispatcher doesn't apply.
    # The slot metadata is still useful for selection-listing / future
    # drill-down hooks.
    phs_register_slot(
      switch_key,
      type    = "flat",
      scope   = .infer_slot_scope(switch_key, context),
      default = x$selected,
      session = session
    )
  }

  list(ui = ui, server = server)
}
