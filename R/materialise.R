#' Materialise Content Descriptors
#'
#' @description
#' S3 generic and methods that convert content descriptor objects into Shiny
#' UI elements and server functions. This is the bridge between the
#' declarative content descriptors (Layer 2) and the rendered Shiny
#' application (Layer 4).
#'
#' Each method returns a list with two elements:
#' \describe{
#'   \item{ui}{A Shiny UI element (htmltools tag, tagList, or bslib component).}
#'   \item{server}{A function with signature \code{function(input, output,
#'     session)}, or \code{NULL} if no server logic is needed.}
#' }
#'
#' @param x A content descriptor object inheriting from \code{"phs_content"}.
#' @param ns A Shiny namespace function (from \code{shiny::NS()}).
#'   Used for module-level ID isolation.
#' @param context Named list. Positional context for ID generation:
#'   \code{page_index}, \code{section_index}, \code{item_index},
#'   \code{config}.
#' @param ... Additional arguments passed to methods.
#'
#' @return A list with \code{$ui} and \code{$server} elements.
#'
#' @importFrom graphics plot.new text
#'
#' @name materialise
#' @keywords internal
NULL


#' @rdname materialise
#' @keywords internal
#' @export
materialise <- function(x, ns = shiny::NS(NULL), context = list(), ...) {
  UseMethod("materialise")
}

#' @rdname materialise
#' @keywords internal
#' @export
materialise.default <- function(x, ns = shiny::NS(NULL),
                                context = list(), ...) {
  stop(
    sprintf(
      paste0(
        "Cannot materialise object of class '%s'. ",
        "Expected a phs_content descriptor."
      ),
      paste(class(x), collapse = "/")
    ),
    call. = FALSE
  )
}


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

    # Server function for data-driven KPI
    server_func <- function(input, output, session) {
      if (!is.null(session)) session$userData[["phs_page_id"]] <- context$page_id

      # Component panel (if present): run in nested module
      if (!is.null(panel_result$server)) {
        shiny::moduleServer(kpi_id, panel_result$server)
      }

      # Get data with both page and component filters applied
      get_data <- make_filtered_reactive(x$data, x$filters, context_comp)(session)

      # Compute and render KPI value - use bare ID, moduleServer will namespace it
      output[[kpi_id]] <- shiny::renderText({
        df <- get_data()

        # Check that column exists
        if (!x$column %in% names(df)) {
          return("\u2014")  # Em dash for missing column
        }

        # Get column data
        col_data <- df[[x$column]]

        # Compute aggregation
        value <- tryCatch(
          {
            switch(
              x$agg,
              sum = sum(col_data, na.rm = TRUE),
              mean = mean(col_data, na.rm = TRUE),
              count = length(col_data),
              max = max(col_data, na.rm = TRUE),
              min = min(col_data, na.rm = TRUE),
              NA  # Unknown aggregation
            )
          },
          error = function(e) {
            warning(
              sprintf("KPI '%s' computation failed: %s", x$title, e$message),
              call. = FALSE
            )
            NA
          }
        )

        # Format value
        format_kpi_value(value, x$format)
      })
    }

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

  # Server function - closes over the descriptor data
  server_func <- function(input, output, session) {
    if (!is.null(session)) session$userData[["phs_page_id"]] <- context$page_id

    # Component panel: run in its own nested module so inputs are correctly
    # scoped to the composed namespace (page_id + table_id).
    # session$userData is shared across all module levels, so switch/filter
    # reactives written here are visible to the outer server context.
    if (!is.null(panel_result$server)) {
      shiny::moduleServer(table_id, panel_result$server)
    }

    # Get data with both page filters and component filters applied
    get_data <- make_filtered_reactive(x$data, x$filters, context_comp)(session)

    # Filter caption: updates reactively as filters change
    # Uses bare caption_id — moduleServer adds page_id prefix automatically
    if (!is.null(x$filters)) {
      caption_r <- build_component_filter_caption(
        session           = session,
        page_id           = context$page_id,
        component_filters = x$filters,
        filter_descriptors = context$filter_descriptors %||% list(),
        data_r            = get_data
      )
      output[[caption_id]] <- shiny::renderUI({ caption_r() })
      if (inherits(output, "shinyoutput")) {
        shiny::outputOptions(output, caption_id, suspendWhenHidden = FALSE)
      }
    }

    # Use bare ID - moduleServer will namespace it automatically
    output[[table_id]] <- DT::renderDT({
      data_value <- get_data()

      DT::datatable(
        data_value,
        options = build_dt_options(data_value, x$page_length, x$searchable),
        class = "table phs-data-table",
        rownames = FALSE,
        escape = FALSE,
        selection = "none"
      )
    })

    # Download handler for CSV export
    if (isTRUE(x$download)) {
      # Use bare ID - moduleServer will namespace it automatically
      output[[paste0(table_id, "_download")]] <- shiny::downloadHandler(
        filename = function() {
          # Use caption for filename, or default to "data"
          fname <- if (!is.null(x$caption)) {
            # Clean filename: remove special characters
            gsub("[^A-Za-z0-9_-]", "_", x$caption)
          } else {
            "data"
          }
          paste0(fname, "_", format(Sys.Date(), "%Y%m%d"), ".csv")
        },
        content = function(file) {
          data_value <- get_data()  # Use reactive (filtered) data
          utils::write.csv(data_value, file, row.names = FALSE)
        }
      )
    }
  }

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
  server_func <- function(input, output, session) {
    # Expose page_id so phs_get_data() and get_active_filters() work in
    # phs_custom() server functions on the same page without needing the
    # internal key format.
    if (!is.null(session)) session$userData[["phs_page_id"]] <- context$page_id

    # Component panel: run in nested module (shares session$userData with page)
    if (!is.null(panel_result$server)) {
      shiny::moduleServer(chart_id, panel_result$server)
    }

    # Get data with both page and component filters applied
    get_data <- if (!is.null(x$data)) {
      make_filtered_reactive(x$data, x$filters, context_comp)(session)
    } else {
      NULL
    }

    # Filter caption: updates reactively as filters change
    if (!is.null(x$filters)) {
      chart_caption_r <- build_component_filter_caption(
        session            = session,
        page_id            = context$page_id,
        component_filters  = x$filters,
        filter_descriptors = context$filter_descriptors %||% list(),
        data_r             = get_data
      )
      output[[chart_caption_id]] <- shiny::renderUI({ chart_caption_r() })
      if (inherits(output, "shinyoutput")) {
        shiny::outputOptions(output, chart_caption_id, suspendWhenHidden = FALSE)
      }
    }

    # Render chart - use bare ID, moduleServer will namespace it
    # Only pass filtered data when render_func has a parameter named 'data'.
    # Checking by name prevents silently passing a dataframe to functions that
    # accept varargs or unrelated optional parameters.
    render_func_has_data_param <- "data" %in% names(formals(x$render_func))

    if (x$type == "plotly") {
      output[[chart_id]] <- plotly::renderPlotly({
        if (!is.null(get_data) && render_func_has_data_param) {
          data_value <- get_data()
          shiny::validate(
            shiny::need(
              nrow(data_value) > 0,
              "No data matches the current filters."
            )
          )
          x$render_func(data_value)
        } else {
          x$render_func()
        }
      })
    } else {
      output[[chart_id]] <- shiny::renderPlot(
        {
          if (!is.null(get_data) && render_func_has_data_param) {
            data_value <- get_data()
            shiny::validate(
              shiny::need(
                nrow(data_value) > 0,
                "No data matches the current filters."
              )
            )
            x$render_func(data_value)
          } else {
            x$render_func()
          }
        },
        alt = x$alt_text %||% ""
      )
    }

    # Render data table if enabled - use bare ID
    if (!is.null(x$data) && isTRUE(x$show_data_tab)) {
      output[[paste0(chart_id, "_data")]] <- DT::renderDT({
        # Use filtered data
        data_value <- get_data()

        DT::datatable(
          data_value,
          options = build_dt_options(data_value, page_length = 10L),
          class = "table phs-data-table",
          rownames = FALSE,
          selection = "none"
        )
      })
    }

    # Download handler for chart export - use bare ID
    if (isTRUE(x$download)) {
      output[[paste0(chart_id, "_download")]] <- shiny::downloadHandler(
        filename = function() {
          # Use title for filename, or default to "chart"
          fname <- if (!is.null(x$title)) {
            # Clean filename: remove special characters
            gsub("[^A-Za-z0-9_-]", "_", x$title)
          } else {
            "chart"
          }
          paste0(fname, "_", format(Sys.Date(), "%Y%m%d"), ".png")
        },
        content = function(file) {
          if (x$type == "plotly") {
            # For plotly, attempt to use webshot2 or show helpful message
            if (requireNamespace("webshot2", quietly = TRUE)) {
              tryCatch({
                # Use webshot2 to capture plotly - pass filtered data
                temp_html <- tempfile(fileext = ".html")
                plotly_obj <- if (!is.null(get_data) && render_func_has_data_param) {
                  x$render_func(get_data())
                } else {
                  x$render_func()
                }
                htmlwidgets::saveWidget(plotly_obj, temp_html)
                webshot2::webshot(temp_html, file, vwidth = 1200, vheight = 600)
                unlink(temp_html)
              }, error = function(e) {
                # Fallback if webshot2 fails
                grDevices::png(file, width = 1200, height = 600, res = 96)
                plot.new()
                text(0.5, 0.5,
                     "Unable to export plotly chart.\nPlease use browser screenshot.",
                     cex = 1.2)
                grDevices::dev.off()
              })
            } else {
              # No webshot2 available
              grDevices::png(file, width = 1200, height = 600, res = 96)
              plot.new()
              text(0.5, 0.5,
                   "Install 'webshot2' package for plotly export.",
                   cex = 1.2)
              grDevices::dev.off()
            }
          } else {
            # For static plots, re-execute render function
            # This handles both base R plots and ggplot2/grid graphics

            # Return an informative PNG if filters produced no data
            if (!is.null(get_data) && render_func_has_data_param) {
              if (nrow(get_data()) == 0) {
                grDevices::png(file, width = 1200, height = 600, res = 96,
                               bg = "white")
                graphics::plot.new()
                graphics::text(0.5, 0.5, "No data matches the current filters.",
                               cex = 1.2)
                grDevices::dev.off()
                return(invisible(NULL))
              }
            }

            grDevices::png(file, width = 1200, height = 600, res = 96,
                           bg = "white")
            tryCatch(
              {
                # Pass filtered data only if render_func accepts it
                result <- if (!is.null(get_data) && render_func_has_data_param) {
                  x$render_func(get_data())
                } else {
                  x$render_func()
                }
                # If result is a ggplot object, print it explicitly
                if (inherits(result, "ggplot")) {
                  print(result)
                } else if (inherits(result, c("grob", "gTree"))) {
                  # If it's a grid object, draw it
                  grid::grid.draw(result)
                }
                # For base R plots, the function already draws to the device
              },
              error = function(e) {
                plot.new()
                text(0.5, 0.5, paste("Error exporting chart:", e$message),
                     cex = 1.2)
              }
            )
            grDevices::dev.off()
          }
        }
      )

      # Add table download handler for data tab - use bare ID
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
            # Use filtered data
            data_value <- get_data()
            utils::write.csv(data_value, file, row.names = FALSE)
          }
        )
      }
    }
  }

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
#' @keywords internal
#' @export
materialise.phs_custom <- function(x, ns = shiny::NS(NULL),
                                   context = list(), ...) {
  # UI can be a function taking ns, or a raw tag
  ui <- if (is.function(x$ui)) x$ui(ns) else x$ui

  list(ui = ui, server = x$server)
}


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

  # ── Resolve the effective control panel descriptor ──────────────────────────
  # `x$controls` may be:
  #   NULL     → smart default: render an implicit panel iff the app declares
  #              global_controls, so global filters always have UI to manage.
  #   FALSE    → opt out: never render a panel on this page. Warn if global
  #              filters exist, because hidden filters still mutate the data
  #              consumed by components on this page.
  #   phs_control_panel(...) → use as-is.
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

