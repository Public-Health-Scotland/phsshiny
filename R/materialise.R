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
    kpi_id <- generate_content_id(
      context$page_index %||% 1L,
      context$section_index,
      "kpi",
      context$item_index %||% 1L
    )
    namespaced_id <- ns(kpi_id)

    # Build flat KPI card with reactive value output
    ui <- htmltools::tags$div(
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

    # Server function for data-driven KPI
    server_func <- function(input, output, session) {
      if (!is.null(session)) session$userData[["phs_page_id"]] <- context$page_id

      # Get data with filters applied via shared helper
      get_data <- make_filtered_reactive(x$data, x$filters, context)(session)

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

  # Build card - use wrapper div like tabbed charts to avoid bslib height constraints
  card_ui <- htmltools::div(
    class = "phs-table-container",  # Custom class for CSS targeting
    bslib::card(
      full_screen = FALSE,
      fill = FALSE,       # Prevent bslib fill height constraints
      height = NULL,      # Don't constrain height
      card_header_content,
      bslib::card_body(
        class = "phs-table-body",
        fillable = FALSE,  # Prevent fill behavior in body
        DT::DTOutput(namespaced_id)
      ),
      card_footer
    )
  )

  # Server function - closes over the descriptor data
  server_func <- function(input, output, session) {
    if (!is.null(session)) session$userData[["phs_page_id"]] <- context$page_id

    # Get data with filtering applied via shared helper
    get_data <- make_filtered_reactive(x$data, x$filters, context)(session)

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

  # Build card - tabbed if data tab enabled, standard card otherwise
  if (!is.null(x$data) && isTRUE(x$show_data_tab)) {
    # For tabbed interface, use navset_card_tab directly (not nested in card)
    # This avoids double wrapping and height constraints
    card_ui <- htmltools::div(
      class = "phs-chart-container",
      `data-phs-tab-download` = TRUE,  # Enables external JS tab-download toggle
      card_header_content,
      bslib::navset_card_tab(
        id = paste0(namespaced_id, "_tabs"),  # ID for tracking active tab
        full_screen = FALSE,
        bslib::nav_panel(
          "Chart",
          output_el
        ),
        bslib::nav_panel(
          "Data",
          DT::DTOutput(paste0(namespaced_id, "_data"))
        ),
        footer = card_footer
      )
    )
  } else {
    # Standard card with height: auto - use wrapper div for consistent structure
    card_ui <- htmltools::div(
      class = "phs-chart-container",  # Same class as tabbed charts
      bslib::card(
        full_screen = FALSE,
        fill = FALSE,       # Prevent bslib fill height constraints
        height = NULL,      # Don't constrain height
        card_header_content,
        bslib::card_body(
          class = "phs-chart-body",
          fillable = FALSE,  # Prevent fill behavior in body
          output_el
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

    # Get data with filters applied via shared helper (if data is provided)
    get_data <- if (!is.null(x$data)) {
      make_filtered_reactive(x$data, x$filters, context)(session)
    } else {
      NULL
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

  # Materialise filter panel if present
  filter_panel_result <- NULL
  if (!is.null(x$filters)) {
    filter_panel_result <- materialise(
      x$filters,
      ns = page_ns,
      context = c(context, list(
        component_type = "filter_panel",
        page_id = page_id  # Pass page_id for filter namespacing
      ))
    )
  }

  # Collect filter descriptors from filter panel for passing to components
  filter_descriptors <- if (!is.null(x$filters)) {
    x$filters$filters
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
      has_filters = !is.null(x$filters),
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

  # Build page header row: h1 + optional filter toggle button (same row)
  filter_panel_id <- paste0(page_id, "-filter-panel")

  if (!is.null(filter_panel_result)) {
    # Header row with h1 and filter button side-by-side
    page_header_row <- htmltools::tags$div(
      class = "phs-page-header-row",
      if (!is.null(heading_text)) {
        htmltools::tags$h1(class = "phs-page-heading", heading_text)
      },
      htmltools::tags$button(
        class = "btn phs-filter-btn",
        type = "button",
        `data-bs-toggle` = "collapse",
        `data-bs-target` = paste0("#", filter_panel_id),
        `aria-expanded` = if (isTRUE(x$filters$open)) "true" else "false",
        `aria-controls` = filter_panel_id,
        bsicons::bs_icon("funnel"),
        htmltools::tags$span(
          class = "phs-filter-btn-label",
          x$filters$title %||% "Filters"
        ),
        shiny::uiOutput(page_ns("filter_count_badge"), inline = TRUE)
      )
    )

    # Filter summary bar (shows active filters when panel is collapsed)
    filter_summary_bar <- htmltools::tags$div(
      class = "phs-filter-summary-bar",
      role = "status",
      `aria-live` = "polite",
      shiny::uiOutput(page_ns("filter_summary"))
    )

    page_content <- htmltools::tags$main(
      id = paste0("main-content-", page_id),
      class = "phs-main-content",
      role = "main",
      page_header_row,
      filter_summary_bar,
      filter_panel_result$ui,  # collapsible filter panel
      htmltools::tagList(child_uis)
    )
  } else {
    # No filters — simple heading + sections
    page_content <- htmltools::tags$main(
      id = paste0("main-content-", page_id),
      class = "phs-main-content",
      role = "main",
      if (!is.null(heading_text)) {
        htmltools::tags$h1(class = "phs-page-heading", heading_text)
      },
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
# phs_filter_panel -> Bootstrap 5 collapse filter panel
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_panel <- function(x, ns = shiny::NS(NULL),
                                          context = list(), ...) {
  page_id <- context$page_id %||% "global"
  panel_id <- x$id %||% paste0(page_id, "-filter-panel")
  is_open <- isTRUE(x$open)

  # Materialise filters
  filter_results <- lapply(seq_along(x$filters), function(i) {
    materialise(
      x$filters[[i]],
      ns = ns,
      context = c(context, list(filter_index = i))
    )
  })

  filter_uis <- lapply(filter_results, function(r) r$ui)
  filter_servers <- Filter(
    Negate(is.null),
    lapply(filter_results, function(r) r$server)
  )

  # Build "Reset All Filters" button
  reset_button <- if (length(x$filters) > 0) {
    shiny::actionButton(
      inputId = ns("reset_filters"),
      label = htmltools::tagList(
        bsicons::bs_icon("arrow-counterclockwise"),
        " Reset All Filters"
      ),
      class = "phs-filter-panel-reset btn btn-outline-primary btn-sm",
      `aria-label` = "Reset all filters"
    )
  } else {
    NULL
  }

  # Build Bootstrap 5 collapse panel (toggled by button in phs-page-header-row)
  ui <- htmltools::tags$div(
    id = panel_id,
    class = if (is_open) "collapse phs-filter-panel-collapse show" else "collapse phs-filter-panel-collapse",
    htmltools::tags$div(
      class = "phs-filter-panel-body",
      htmltools::tags$div(
        class = "phs-filter-controls",
        htmltools::tagList(filter_uis)
      ),
      if (length(x$additional_content) > 0) {
        htmltools::tagList(x$additional_content)
      },
      reset_button
    ),
    phs_filter_accordion_dependency()
  )

  # Compose server
  server <- if (length(filter_servers) > 0 || length(x$filters) > 0) {
    function(input, output, session) {
      # Run filter server functions (registers session$userData filter reactives)
      for (srv in filter_servers) {
        srv(input, output, session)
      }

      # Store filter IDs in session for components to access
      filter_ids <- vapply(x$filters, function(f) f$id, character(1))
      session$userData$page_filter_ids <- filter_ids

      # Active filter count badge — NULL when no filters, badge span otherwise
      output[["filter_count_badge"]] <- shiny::renderUI({
        count <- sum(vapply(x$filters, function(f) {
          key <- paste0(page_id, "_filter_", f$id)
          reactive_fn <- session$userData[[key]]
          if (is.function(reactive_fn) && !is.null(reactive_fn())) 1L else 0L
        }, integer(1)))
        if (count == 0L) {
          NULL
        } else {
          htmltools::tags$span(
            class = "phs-filter-count-badge",
            as.character(count)
          )
        }
      })

      # Summary bar — reuse build_filter_description_reactive
      filter_desc <- build_filter_description_reactive(
        session, page_id, x$filters
      )
      output[["filter_summary"]] <- shiny::renderUI({
        filter_desc()
      })

      # Reset All Filters button
      if (length(x$filters) > 0) {
        shiny::observeEvent(input$reset_filters, {
          for (filter in x$filters) {
            filter_id <- filter$id
            if (inherits(filter, "phs_filter_select")) {
              shiny::updateSelectizeInput(session, filter_id,
                                         selected = filter$selected)
            } else if (inherits(filter, "phs_filter_range")) {
              shiny::updateSliderInput(session, filter_id,
                                      value = filter$value)
            } else if (inherits(filter, "phs_filter_date_range")) {
              shiny::updateDateRangeInput(session, filter_id,
                                         start = filter$value[1],
                                         end = filter$value[2])
            } else if (inherits(filter, "phs_filter_checkbox_group")) {
              shiny::updateCheckboxGroupInput(session, filter_id,
                                             selected = filter$selected)
            } else if (inherits(filter, "phs_filter_custom")) {
              default_val <- filter$default_value %||% FALSE
              if (is.logical(default_val) && length(default_val) == 1L) {
                shiny::updateCheckboxInput(session, filter_id,
                                           value = default_val)
              } else if (is.numeric(default_val)) {
                shiny::updateNumericInput(session, filter_id,
                                          value = default_val)
              } else if (is.character(default_val) && length(default_val) == 1L) {
                shiny::updateTextInput(session, filter_id,
                                       value = default_val)
              } else if (is.character(default_val)) {
                shiny::updateSelectInput(session, filter_id,
                                         selected = default_val)
              }
            }
          }
        })
      }
    }
  } else {
    NULL
  }

  list(ui = ui, server = server)
}


# ==============================================================================
# Filter materialisation methods
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_select <- function(x, ns = shiny::NS(NULL),
                                          context = list(), ...) {
  sentinel <- PHS_FILTER_ALL_SENTINEL
  has_all <- !is.null(x$all_option)

  # Build the full choices list: all_option (sentinel) first, then user choices
  all_choices <- if (has_all) {
    c(stats::setNames(sentinel, x$all_option), x$choices)
  } else {
    x$choices
  }

  # Selectize options: keep items visible in the dropdown (hideSelected = FALSE)
  # so users can see and toggle them like checkboxes.
  selectize_opts <- list(
    hideSelected = FALSE,
    closeAfterSelect = FALSE  # Dropdown stays open while selecting
  )
  if (x$multiple) {
    selectize_opts$plugins <- list("remove_button")
  }

  # For multi-select with all_option: enforce mutual exclusivity entirely
  # client-side via selectize's onInitialize callback. This avoids a
  # server round-trip (updateSelectizeInput) that would close the dropdown.
  #
  # Behaviour:
  #   - Selecting all_option while others are selected → keep only all_option
  #   - Selecting any other item while all_option is selected → drop all_option
  #   - Removing the last selected item → restore all_option automatically
  #   - The all_option tag does not show a remove (×) button
  if (x$multiple && has_all) {
    selectize_opts$onInitialize <- I(paste0(
      'function() {',
      '  var self = this;',
      '  var sentinel = "', sentinel, '";',
      '  var updating = false;',

      # Hide the × button on the all_option tag
      '  function styleAllTag() {',
      '    self.$control',
      '      .find("[data-value=\'" + sentinel + "\'] > .remove")',
      '      .hide();',
      '  }',

      # item_add: called when user selects an option from the dropdown
      '  self.on("item_add", function(value) {',
      '    styleAllTag();',
      '    if (updating) return;',
      '    updating = true;',
      '    var current = self.getValue();',
      '    if (!Array.isArray(current)) current = current ? [current] : [];',
      # User selected all_option while others were selected → keep only all_option
      '    if (value === sentinel && current.length > 1) {',
      '      self.clear(true);',
      '      self.addItem(sentinel, true);',
      '      self.$input.trigger("change");',
      # User selected something else while all_option was active → drop all_option
      '    } else if (value !== sentinel && current.indexOf(sentinel) !== -1) {',
      '      self.removeItem(sentinel, true);',
      '      self.$input.trigger("change");',
      '    }',
      '    updating = false;',
      '  });',

      # item_remove: called when user clicks × on a tag
      '  self.on("item_remove", function() {',
      '    if (updating) return;',
      '    var current = self.getValue();',
      '    if (!Array.isArray(current)) current = current ? [current] : [];',
      # Nothing left selected → restore all_option automatically
      '    if (current.length === 0) {',
      '      updating = true;',
      '      self.addItem(sentinel, true);',
      '      self.$input.trigger("change");',
      '      updating = false;',
      '      styleAllTag();',
      '    }',
      '  });',
      '}'
    ))
  }

  ui <- shiny::selectizeInput(
    inputId = ns(x$id),
    label = x$label,
    choices = all_choices,
    selected = x$selected,
    multiple = x$multiple,
    options = selectize_opts
  )

  page_id <- context$page_id %||% "global"
  filter_key <- paste0(page_id, "_filter_", x$id)

  server <- function(input, output, session) {
    # Store filter reactive with page-scoped key.
    # Mutual exclusivity is handled client-side; server just reads the result.
    session$userData[[filter_key]] <- shiny::reactive({
      val <- input[[x$id]]

      # No filter when nothing is selected or all_option is active
      if (is.null(val) || length(val) == 0L) return(NULL)
      if (has_all && sentinel %in% val) return(NULL)

      list(
        id = x$id,
        column = x$column,
        operator = if (x$multiple) "%in%" else "==",
        value = val
      )
    })
  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_range <- function(x, ns = shiny::NS(NULL),
                                         context = list(), ...) {
  ui <- shiny::sliderInput(
    inputId = ns(x$id),
    label = x$label,
    min = x$min,
    max = x$max,
    value = x$value,
    step = x$step
  )

  server <- function(input, output, session) {
    filter_value <- shiny::reactive({
      input[[x$id]]
    })

    # Store filter reactive with page-scoped key to prevent leakage
    page_id <- context$page_id %||% "global"
    filter_key <- paste0(page_id, "_filter_", x$id)
    session$userData[[filter_key]] <- shiny::reactive({
      val <- filter_value()
      if (is.null(val)) return(NULL)

      list(
        id = x$id,
        column = x$column,
        operator = "between",
        value = val
      )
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
    inputId = ns(x$id),
    label = x$label,
    start = x$value[1],
    end = x$value[2],
    min = x$start,
    max = x$end
  )

  server <- function(input, output, session) {
    filter_value <- shiny::reactive({
      input[[x$id]]
    })

    # Store filter reactive with page-scoped key to prevent leakage
    page_id <- context$page_id %||% "global"
    filter_key <- paste0(page_id, "_filter_", x$id)
    session$userData[[filter_key]] <- shiny::reactive({
      val <- filter_value()
      if (is.null(val) || length(val) != 2) return(NULL)

      list(
        id = x$id,
        column = x$column,
        operator = "date_between",
        value = val
      )
    })

  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_checkbox_group <- function(x, ns = shiny::NS(NULL),
                                                   context = list(), ...) {
  ui <- shiny::checkboxGroupInput(
    inputId = ns(x$id),
    label = x$label,
    choices = x$choices,
    selected = x$selected
  )

  server <- function(input, output, session) {
    filter_value <- shiny::reactive({
      input[[x$id]]
    })

    # Store filter reactive with page-scoped key to prevent leakage
    page_id <- context$page_id %||% "global"
    filter_key <- paste0(page_id, "_filter_", x$id)
    session$userData[[filter_key]] <- shiny::reactive({
      val <- filter_value()
      if (is.null(val) || length(val) == 0) return(NULL)

      list(
        id = x$id,
        column = x$column,
        operator = "%in%",
        value = val
      )
    })

  }

  list(ui = ui, server = server)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_filter_custom <- function(x, ns = shiny::NS(NULL),
                                          context = list(), ...) {
  # Build UI (either function or tag)
  ui <- if (is.function(x$ui)) {
    x$ui(ns)
  } else {
    x$ui
  }

  server <- function(input, output, session) {
    filter_value <- shiny::reactive({
      input[[x$id]]
    })

    # Store filter reactive with page-scoped key to prevent leakage
    page_id <- context$page_id %||% "global"
    filter_key <- paste0(page_id, "_filter_", x$id)
    session$userData[[filter_key]] <- shiny::reactive({
      val <- filter_value()
      # Treat NULL and FALSE as "no filter active"
      # FALSE is the default for checkbox-based custom filters
      if (is.null(val) || identical(val, FALSE)) return(NULL)

      list(
        id = x$id,
        column = x$column,
        operator = "custom",
        value = val,
        filter_func = x$filter_func
      )
    })

  }

  list(ui = ui, server = server)
}
