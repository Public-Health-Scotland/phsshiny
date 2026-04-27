# materialise_components.R - leaf renderer materialise methods
#
# Component descriptors render a single self-contained widget. Two groups
# share this file because they both produce leaf UI (no descendant
# materialisation):
#
#   Data components - rendered by analysts inside phs_section() bodies.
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
#       materialise.phs_filter_date_range   start/end date inputs
#       materialise.phs_filter_custom       arbitrary filter logic + UI
#       materialise.phs_switch              segmented toggle (display mode)


# ==============================================================================
# phs_kpi -> flat KPI card
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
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
    direction <- x$trend_direction %||%
      detect_trend_direction(x$trend)

    trend_class <- switch(
      direction,
      up = "phs-trend-positive",
      down = "phs-trend-negative",
      "phs-trend-neutral"
    )

    trend_icon <- switch(
      direction,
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
    kpi_id        <- kpi_id_for_panel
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
        class = "phs-kpi-value",
        shiny::textOutput(namespaced_id, inline = TRUE)
      ),
      trend_ui,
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
      x            = x,
      component_id = kpi_id,
      context_comp = context_comp,
      panel_result = panel_result,
      caption_id   = NULL,  # KPIs don't render a filter caption
      render_body  = function(input, output, session, get_data) {
        output[[kpi_id]] <- shiny::renderText({
          df <- get_data()
          if (!x$column %in% names(df)) {
            return("\u2014")  # em dash for missing column
          }
          col_data <- df[[x$column]]
          value <- tryCatch(
            switch(
              x$agg,
              sum   = sum(col_data, na.rm = TRUE),
              mean  = mean(col_data, na.rm = TRUE),
              count = length(col_data),
              max   = max(col_data, na.rm = TRUE),
              min   = min(col_data, na.rm = TRUE),
              NA  # unknown aggregation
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
      htmltools::tags$div(class = "phs-kpi-value", x$value),
      trend_ui,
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
#' @export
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
  component_id   <- if (!is.null(x$controls)) paste0("comp_", table_id) else NULL
  context_comp   <- if (!is.null(component_id)) {
    c(context, list(component_id = component_id))
  } else {
    context
  }
  panel_result   <- if (!is.null(x$controls)) {
    panel_ns <- shiny::NS(ns(table_id))   # Composed namespace: page + table
    materialise(x$controls, ns = panel_ns, context = c(context, list(
      scope        = "component",
      component_id = component_id,
      page_id      = context$page_id
    )))
  } else {
    NULL
  }

  # Build metadata footer
  metadata_footer <- build_metadata_footer(x$metadata)

  # Build card footer with download button, data link, and metadata
  card_footer <- NULL
  if (isTRUE(x$download) || !is.null(metadata_footer) ||
      (!is.null(x$metadata) && isTRUE(context$has_about_data_page))) {
    footer_content <- list()

    # Left side: metadata
    if (!is.null(metadata_footer)) {
      footer_content$metadata <- metadata_footer
    }

    # Right side: download button + "About this data" link
    right_side_items <- htmltools::tagList()

    # Add "About this data" link if metadata present and page exists
    if (!is.null(x$metadata) && length(x$metadata) > 0) {
      if (isTRUE(context$has_about_data_page)) {
        right_side_items <- htmltools::tagAppendChild(
          right_side_items,
          phs_internal_link("About this data", PAGE_ID_DATA)
        )
      }
    }

    # Add download button (CSV for tables)
    if (isTRUE(x$download)) {
      download_id <- paste0(namespaced_id, "_download")
      right_side_items <- htmltools::tagAppendChild(
        right_side_items,
        build_download_button(
          download_id,
          label = "Download CSV",
          icon_name = "download"
        )
      )
    }

    # Combine right side items
    if (length(right_side_items) > 0) {
      footer_content$right <- htmltools::tags$div(
        style = "display: flex; align-items: center; gap: 16px;",
        right_side_items
      )
    }

    # Build footer layout
    if (length(footer_content) == 1) {
      card_footer <- bslib::card_footer(footer_content[[1]])
    } else {
      card_footer <- bslib::card_footer(
        htmltools::tags$div(
          class = "phs-card-footer-layout",
          htmltools::tags$div(
            class = "phs-card-footer-left",
            footer_content$metadata
          ),
          htmltools::tags$div(
            class = "phs-card-footer-right",
            footer_content$right
          )
        )
      )
    }
  }

  # Build card header with title/subtitle INSIDE the card
  card_header_content <- NULL
  if (!is.null(x$caption) || !is.null(x$subtitle)) {
    title_el <- if (!is.null(x$caption)) {
      htmltools::tags$div(class = "phs-table-title", x$caption)
    }
    subtitle_el <- if (!is.null(x$subtitle)) {
      htmltools::tags$div(class = "phs-table-subtitle", x$subtitle)
    }
    card_header_content <- bslib::card_header(
      class = "phs-table-header",
      title_el,
      subtitle_el
    )
  }

  # Filter caption output — rendered reactively so it updates with filter state
  caption_id <- paste0(table_id, "_caption")
  caption_ui <- shiny::uiOutput(ns(caption_id))

  # Component panel goes in its own card_header so bslib treats it as a
  # card-slot element and preserves DOM order without auto-wrapping.
  # The panel renders above the table content and is visually integrated
  # into the card header area (transparent background, bottom border only).
  card_ui <- htmltools::div(
    class = "phs-table-container",
    bslib::card(
      full_screen = FALSE,
      fill = FALSE,
      height = NULL,
      card_header_content,
      if (!is.null(panel_result)) bslib::card_header(class = "p-0", panel_result$ui),
      bslib::card_body(
        class = "p-0",
        fillable = FALSE,
        caption_ui,
        htmltools::div(class = "phs-table-body", DT::DTOutput(namespaced_id))
      ),
      card_footer
    )
  )

  # Server: scaffolding (page_id stash, panel module, filtered-data
  # reactive, filter caption) is delegated to build_data_component_server;
  # this callback owns the DT-specific render plus the optional CSV
  # download handler.
  server_func <- build_data_component_server(
    x            = x,
    component_id = table_id,
    context_comp = context_comp,
    panel_result = panel_result,
    caption_id   = caption_id,
    render_body  = function(input, output, session, get_data) {
      output[[table_id]] <- DT::renderDT({
        data_value <- get_data()
        DT::datatable(
          data_value,
          options   = build_dt_options(data_value, x$page_length, x$searchable),
          class     = "table phs-data-table",
          rownames  = FALSE,
          escape    = FALSE,
          selection = "none"
        )
      })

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
#' @export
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

  # Build metadata footer
  metadata_footer <- build_metadata_footer(x$metadata)

  # Build footer with download buttons and metadata
  # For tabbed charts, we need both image and table download buttons
  card_footer <- NULL
  if (isTRUE(x$download) || !is.null(metadata_footer)) {
    footer_content <- list()

    # Left side: metadata
    if (!is.null(metadata_footer)) {
      footer_content$metadata <- metadata_footer
    }

    # Right side: download buttons
    if (isTRUE(x$download)) {
      if (!is.null(x$data) && isTRUE(x$show_data_tab)) {
        # Both download buttons, controlled by tab visibility
        download_id_image <- paste0(namespaced_id, "_download")
        download_id_table <- paste0(namespaced_id, "_download_table")

        footer_content$download <- htmltools::tagList(
          # Image download - shown on Chart tab
          htmltools::tags$div(
            id = paste0(namespaced_id, "_btn_image"),
            class = "phs-download-container",
            `data-phs-download-chart` = TRUE,
            build_download_button(
              download_id_image,
              label = "Export image",
              icon_name = "image"
            )
          ),
          # Table download - shown on Data tab
          htmltools::tags$div(
            id = paste0(namespaced_id, "_btn_table"),
            class = "phs-download-container",
            `data-phs-download-data` = TRUE,
            style = "display: none;",  # Hidden by default
            build_download_button(
              download_id_table,
              label = "Download table",
              icon_name = "download"
            )
          )
        )
      } else {
        # Single download button
        download_id <- paste0(namespaced_id, "_download")
        footer_content$download <- build_download_button(
          download_id,
          label = "Export image",
          icon_name = "image"
        )
      }
    }

    # Build footer layout
    if (length(footer_content) == 1) {
      card_footer <- bslib::card_footer(footer_content[[1]])
    } else {
      card_footer <- bslib::card_footer(
        htmltools::tags$div(
          class = "phs-card-footer-layout",
          htmltools::tags$div(
            class = "phs-card-footer-left",
            footer_content$metadata
          ),
          htmltools::tags$div(
            class = "phs-card-footer-right",
            footer_content$download
          )
        )
      )
    }
  }

  # Build card header with title/subtitle INSIDE the card
  card_header_content <- NULL
  if (!is.null(x$title) || !is.null(x$subtitle)) {
    title_el <- if (!is.null(x$title)) {
      htmltools::tags$div(class = "phs-chart-title", x$title)
    }
    subtitle_el <- if (!is.null(x$subtitle)) {
      htmltools::tags$div(class = "phs-chart-subtitle", x$subtitle)
    }
    card_header_content <- bslib::card_header(
      class = "phs-chart-header",
      title_el,
      subtitle_el
    )
  }

  # Filter caption output — rendered reactively so it updates with filter state
  chart_caption_id <- paste0(chart_id, "_caption")
  chart_caption_ui <- shiny::uiOutput(ns(chart_caption_id))

  # Build card - tabbed if data tab enabled, standard card otherwise
  if (!is.null(x$data) && isTRUE(x$show_data_tab)) {
    # Tabbed chart: single bslib::card() with the component panel between the
    # card header (title) and the tab navigation, ensuring controls always sit
    # above the Chart / Data switch rather than below it.
    # Bootstrap 5 native tabs (data-bs-toggle) are used so the component panel
    # can be placed as a direct child of the card, before the tab nav.
    tab_chart_id <- paste0(namespaced_id, "_tab_chart")
    tab_data_id  <- paste0(namespaced_id, "_tab_data")

    tab_nav <- htmltools::tags$ul(
      class = "nav nav-tabs phs-chart-nav-tabs",
      role  = "tablist",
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

    tab_content <- htmltools::tags$div(
      class = "tab-content phs-chart-tab-content",
      htmltools::tags$div(
        class             = "tab-pane fade show active phs-chart-body",
        id                = tab_chart_id,
        role              = "tabpanel",
        `aria-labelledby` = paste0(tab_chart_id, "_btn"),
        output_el
      ),
      htmltools::tags$div(
        class             = "tab-pane fade",
        id                = tab_data_id,
        role              = "tabpanel",
        `aria-labelledby` = paste0(tab_data_id, "_btn"),
        DT::DTOutput(paste0(namespaced_id, "_data"))
      )
    )

    # Component panel in its own card_header so bslib treats it as a card-slot
    # element (no auto-wrapping). Tab nav and content share a single card_body.
    card_ui <- htmltools::div(
      class = "phs-chart-container",
      `data-phs-tab-download` = TRUE,
      bslib::card(
        full_screen = FALSE,
        fill        = FALSE,
        height      = NULL,
        card_header_content,
        if (!is.null(panel_result)) bslib::card_header(class = "p-0", panel_result$ui),
        bslib::card_body(
          class    = "p-0",
          fillable = FALSE,
          chart_caption_ui,
          tab_nav,
          tab_content
        ),
        card_footer
      )
    )
  } else {
    # Component panel in its own card_header; output in card_body.
    card_ui <- htmltools::div(
      class = "phs-chart-container",
      bslib::card(
        full_screen = FALSE,
        fill = FALSE,
        height = NULL,
        card_header_content,
        if (!is.null(panel_result)) bslib::card_header(class = "p-0", panel_result$ui),
        bslib::card_body(
          class = "p-0",
          fillable = FALSE,
          chart_caption_ui,
          htmltools::div(class = "phs-chart-output-wrapper", output_el)
        ),
        card_footer
      )
    )
  }

  # Server function
  # Server: scaffolding (page_id stash, panel module, filtered-data
  # reactive, filter caption) is delegated to build_data_component_server.
  # The render_body owns chart rendering + optional data-tab table +
  # optional PNG/CSV download handlers. get_data is NULL when x$data is
  # NULL (a chart with a self-contained render_func and no filter binding).
  render_func_has_data_param <- "data" %in% names(formals(x$render_func))

  server_func <- build_data_component_server(
    x            = x,
    component_id = chart_id,
    context_comp = context_comp,
    panel_result = panel_result,
    caption_id   = chart_caption_id,
    render_body  = function(input, output, session, get_data) {
      # Helper: invoke render_func with filtered data when possible. We pass
      # data only when both (a) get_data is wired and (b) render_func has a
      # `data` parameter — checking by name prevents silently feeding a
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
          shiny::validate(shiny::need(
            nrow(get_data()) > 0,
            "No data matches the current filters."
          ))
        }
      }

      if (x$type == "plotly") {
        output[[chart_id]] <- plotly::renderPlotly({
          validate_data()
          call_render()
        })
      } else {
        output[[chart_id]] <- shiny::renderPlot(
          {
            validate_data()
            call_render()
          },
          alt = x$alt_text %||% ""
        )
      }

      # Data tab: shows the filtered data alongside the chart when show_data_tab = TRUE.
      if (!is.null(x$data) && isTRUE(x$show_data_tab)) {
        output[[paste0(chart_id, "_data")]] <- DT::renderDT({
          DT::datatable(
            get_data(),
            options   = build_dt_options(get_data(), page_length = 10L),
            class     = "table phs-data-table",
            rownames  = FALSE,
            selection = "none"
          )
        })
      }

      # PNG download: re-runs render_func into a PNG device. Plotly takes
      # a different path because plotly objects are htmlwidgets, not base
      # graphics — webshot2 captures them when available; otherwise we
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
            if (x$type == "plotly") {
              if (requireNamespace("webshot2", quietly = TRUE)) {
                tryCatch({
                  temp_html <- tempfile(fileext = ".html")
                  htmlwidgets::saveWidget(call_render(), temp_html)
                  webshot2::webshot(temp_html, file,
                                    vwidth = 1200, vheight = 600)
                  unlink(temp_html)
                }, error = function(e) {
                  grDevices::png(file, width = 1200, height = 600, res = 96)
                  plot.new()
                  text(0.5, 0.5,
                       "Unable to export plotly chart.\nPlease use browser screenshot.",
                       cex = 1.2)
                  grDevices::dev.off()
                })
              } else {
                grDevices::png(file, width = 1200, height = 600, res = 96)
                plot.new()
                text(0.5, 0.5,
                     "Install 'webshot2' package for plotly export.",
                     cex = 1.2)
                grDevices::dev.off()
              }
            } else {
              # Static plots: empty filter result becomes a "no data" PNG
              # so the user gets something rather than a broken download.
              if (!is.null(get_data) && render_func_has_data_param &&
                  nrow(get_data()) == 0) {
                grDevices::png(file, width = 1200, height = 600, res = 96,
                               bg = "white")
                graphics::plot.new()
                graphics::text(0.5, 0.5,
                               "No data matches the current filters.",
                               cex = 1.2)
                grDevices::dev.off()
                return(invisible(NULL))
              }

              grDevices::png(file, width = 1200, height = 600, res = 96,
                             bg = "white")
              tryCatch({
                result <- call_render()
                # ggplot needs explicit print to commit to the device;
                # base R draws as a side effect of the render call.
                if (inherits(result, "ggplot")) {
                  print(result)
                } else if (inherits(result, c("grob", "gTree"))) {
                  grid::grid.draw(result)
                }
              }, error = function(e) {
                plot.new()
                text(0.5, 0.5, paste("Error exporting chart:", e$message),
                     cex = 1.2)
              })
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

  list(ui = card_ui, server = server_func)
}


# ==============================================================================
# phs_text -> rendered Markdown in div
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_text <- function(x, ns = shiny::NS(NULL),
                                 context = list(), ...) {
  if (x$is_file) {
    if (!file.exists(x$content)) {
      warning(
        sprintf("Markdown file not found: %s", x$content),
        call. = FALSE
      )
      md_content <- paste("*File not found:", x$content, "*")
    } else {
      md_content <- paste(
        readLines(x$content, warn = FALSE),
        collapse = "\n"
      )
    }
  } else {
    md_content <- x$content
  }

  rendered_html <- markdown::markdownToHTML(
    text = md_content,
    fragment.only = TRUE
  )

  ui <- htmltools::tags$div(
    class = "phs-text-block",
    htmltools::HTML(rendered_html)
  )

  list(ui = ui, server = NULL)
}


# ==============================================================================
# phs_custom -> pass-through
# ==============================================================================

#' @rdname materialise
# ==============================================================================
# Individual filter materialise methods
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_select <- function(x, ns = shiny::NS(NULL),
                                           context = list(), ...) {
  sentinel <- PHS_FILTER_ALL_SENTINEL

  # Build choices as a named list for build_tree_html.
  # Named vector/list: names are display labels, values are option values.
  # Unnamed:           value == label.
  choices_list <- if (!is.null(names(x$choices))) {
    as.list(x$choices)          # preserves name→value mapping
  } else {
    stats::setNames(as.list(x$choices), x$choices)
  }

  # Prepend the "All" option as the first leaf.
  if (!is.null(x$all_option)) {
    choices_list <- c(
      stats::setNames(list(sentinel), x$all_option),
      choices_list
    )
  }

  selected_vals <- if (!is.null(x$selected)) as.character(x$selected) else character(0L)

  tree_html <- build_tree_html(
    choices_list, ns(x$id), selected_vals,
    depth = 0L, max_expand = 1L
  )

  placeholder <- "Select\u2026"

  container_attrs <- list(
    class            = "phs-tree-select",
    id               = ns(x$id),
    `data-input-id`  = ns(x$id),
    `data-placeholder` = placeholder
  )
  if (!x$multiple) {
    container_attrs[["data-max-select"]] <- "1"
  }
  if (!is.null(x$all_option)) {
    container_attrs[["data-has-all-option"]] <- "true"
    container_attrs[["data-all-sentinel"]]   <- sentinel
  }

  label_id <- ns(paste0(x$id, "_label"))

  tree_select_ui <- do.call(htmltools::tags$div, c(container_attrs, list(
    htmltools::tags$button(
      class             = "phs-tree-select-trigger form-select",
      type              = "button",
      `aria-haspopup`   = "tree",
      `aria-expanded`   = "false",
      `aria-labelledby` = label_id,
      htmltools::tags$span(class = "phs-tree-select-display", placeholder)
    ),
    htmltools::tags$div(
      class        = "phs-tree-select-panel",
      hidden       = NA,
      `aria-label` = paste(x$label, "options"),
      htmltools::tags$div(
        class                  = "phs-tree-select-tree",
        role                   = "tree",
        `aria-multiselectable` = if (x$multiple) "true" else "false",
        `aria-labelledby`      = label_id,
        tree_html
      )
    )
  )))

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
    # Server-side fallback: restore sentinel when all items are cleared.
    # The JS capture handler in phs-filter-panel.js handles mutual exclusion
    # (sentinel ↔ non-sentinel) without a round-trip; this observer only
    # catches the edge case where the user clears everything via keyboard.
    if (!is.null(x$all_option) && x$multiple) {
      shiny::observeEvent(input[[x$id]], {
        val <- input[[x$id]]
        if (is.null(val) || length(val) == 0L) {
          session$sendInputMessage(x$id, list(value = list(sentinel)))
        }
      }, ignoreNULL = FALSE)
    }

    session$userData[[fkey]] <- shiny::reactive({
      build_filter_spec(x, input[[x$id]])
    })
  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_range <- function(x, ns = shiny::NS(NULL),
                                          context = list(), ...) {
  min_id <- paste0(x$id, "_min")
  max_id <- paste0(x$id, "_max")

  # Two numeric inputs with en-dash separator, styled to match dateRangeInput.
  # Valid bounds are shown inline in the label "(min – max)" so the input row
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
        ns(min_id), label = NULL,
        value = x$value[1], min = x$min, max = x$max, step = x$step %||% 1
      ),
      htmltools::tags$span(class = "phs-range-sep", "\u2013"),
      shiny::numericInput(
        ns(max_id), label = NULL,
        value = x$value[2], min = x$min, max = x$max, step = x$step %||% 1
      )
    )
  )

  fkey <- make_filter_key(x$id, context)

  server <- function(input, output, session) {
    # Clamp max when min goes above it; clamp min when max goes below it.
    # ignoreInit = TRUE prevents corrections firing on load.
    shiny::observeEvent(input[[min_id]], {
      val_min <- input[[min_id]]
      val_max <- shiny::isolate(input[[max_id]])
      if (is.null(val_min) || is.na(val_min)) return()
      # Enforce lower bound
      if (val_min < x$min) {
        shiny::updateNumericInput(session, min_id, value = x$min)
        return()
      }
      # Clamp max when min exceeds it
      if (!is.null(val_max) && !is.na(val_max) && val_min > val_max) {
        shiny::updateNumericInput(session, max_id, value = val_min)
      }
    }, ignoreNULL = TRUE, ignoreInit = TRUE)

    shiny::observeEvent(input[[max_id]], {
      val_max <- input[[max_id]]
      val_min <- shiny::isolate(input[[min_id]])
      if (is.null(val_max) || is.na(val_max)) return()
      # Enforce upper bound
      if (val_max > x$max) {
        shiny::updateNumericInput(session, max_id, value = x$max)
        return()
      }
      # Clamp min when max goes below it
      if (!is.null(val_min) && !is.na(val_min) && val_max < val_min) {
        shiny::updateNumericInput(session, min_id, value = val_max)
      }
    }, ignoreNULL = TRUE, ignoreInit = TRUE)

    session$userData[[fkey]] <- shiny::reactive({
      val_min <- input[[min_id]]
      val_max <- input[[max_id]]
      if (is.null(val_min) || is.null(val_max) || is.na(val_min) || is.na(val_max)) {
        return(NULL)
      }
      build_filter_spec(x, c(val_min, val_max))
    })
  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_date_range <- function(x, ns = shiny::NS(NULL),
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
  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_custom <- function(x, ns = shiny::NS(NULL),
                                           context = list(), ...) {
  ui <- if (is.function(x$ui)) x$ui(ns) else x$ui

  fkey <- make_filter_key(x$id, context)

  server <- function(input, output, session) {
    session$userData[[fkey]] <- shiny::reactive({
      build_filter_spec(x, input[[x$id]])
    })
  }

  list(ui = ui, server = server)
}


# ==============================================================================
# materialise.phs_switch — segmented button-group control
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_switch <- function(x, ns = shiny::NS(NULL),
                                    context = list(), ...) {
  scope        <- context$scope %||% "page"
  switch_key   <- paste0(
    context$switch_prefix %||% paste0(context$page_id %||% "global", "_switch_"),
    x$id
  )

  choice_labels <- if (!is.null(names(x$choices))) names(x$choices) else x$choices
  choice_values <- if (!is.null(names(x$choices))) unname(x$choices) else x$choices

  # Build Bootstrap 5 btn-check segmented control.
  # The outer div carries the phs-switch-control class so JS can manage the
  # active state (input:checked is inside its own label — CSS can't style the
  # parent label from a child :checked, so JS adds .phs-switch-active).
  btn_items <- lapply(seq_along(choice_values), function(i) {
    val      <- choice_values[[i]]
    lab      <- choice_labels[[i]]
    input_id <- ns(paste0(x$id, "_opt_", i))
    is_sel   <- identical(val, x$selected)
    htmltools::tagList(
      htmltools::tags$input(
        type         = "radio",
        class        = "btn-check",
        name         = ns(x$id),
        id           = input_id,
        value        = val,
        autocomplete = "off",
        `data-phs-switch-input` = ns(x$id),
        checked      = if (is_sel) "" else NULL
      ),
      htmltools::tags$label(
        class = paste("btn btn-outline-secondary phs-switch-option",
                      if (is_sel) "phs-switch-active" else ""),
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
      class        = "btn-group btn-group-sm phs-switch-group",
      role         = "group",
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
  }

  list(ui = ui, server = server)
}
