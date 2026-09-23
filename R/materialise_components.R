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
#       materialise.phs_kpi_data     computed value with optional trend badge
#       materialise.phs_kpi_static   literal value with optional trend badge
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


# Materialise a component's own control panel, when it has one.
#
# A data component (KPI, table, chart) can scope a control panel to itself via
# `controls = phs_control_panel(...)`. The scoping is identical across
# components, so it lives here. The panel, its filters, and the returned context all
# use the component's id so the filtered-data reactive can find them.
#
# Returns a list of `component_id`, `context_comp` (the context to pass on) and
# `panel_result` (the materialised panel). All three are NULL / unchanged when
# the component has no controls.
build_component_panel <- function(x, base_id, ns, context) {
  if (is.null(x$controls)) {
    return(list(
      component_id = NULL, context_comp = context,
      panel_result = NULL
    ))
  }
  component_id <- paste0("comp_", base_id)
  panel_ns <- shiny::NS(ns(base_id)) # composed namespace: page + component
  panel_result <- materialise(x$controls, ns = panel_ns, context = c(
    context,
    list(
      scope = "component", component_id = component_id,
      page_id = context$page_id, component_noun = component_caption_noun(x)
    )
  ))
  list(
    component_id = component_id,
    context_comp = c(context, list(component_id = component_id)),
    panel_result = panel_result
  )
}


# ==============================================================================
# phs_kpi -> flat KPI card
# ==============================================================================

# Build the trend pill span from a resolved trend list, or NULL for no pill.
# The pill is self-describing for screen readers: a good/bad pill shows a
# decorative arrow (a11y = "deco") plus a visually-hidden direction word, so
# direction is conveyed as text and never depends on colour or arrow shape.
# A neutral pill shows no arrow. This works identically for static and reactive.
build_kpi_pill_ui <- function(trend) {
  if (is.null(trend) || is.null(trend$text)) {
    return(NULL)
  }
  direction_word <- NULL
  arrow <- NULL
  if (trend$sentiment %in% c("good", "bad")) {
    arrow <- switch(trend$direction,
      up   = bsicons::bs_icon("arrow-up", a11y = "deco"),
      down = bsicons::bs_icon("arrow-down", a11y = "deco"),
      NULL
    )
    word <- switch(trend$direction,
      up = "Up ",
      down = "Down ",
      NULL
    )
    if (!is.null(word)) {
      direction_word <- htmltools::tags$span(class = "visually-hidden", word)
    }
  }
  htmltools::tags$span(
    class = paste0("phs-kpi-pill phs-kpi-pill--", trend$sentiment),
    direction_word,
    arrow,
    trend$text
  )
}

# Shared KPI card chrome: the header (title plus optional icon chip), and the
# optional subtitle and tag rows. Both KPI methods assemble the same card, so
# the pieces that do not depend on the value live here.
build_kpi_chrome <- function(x) {
  icon_ui <- if (!is.null(x$icon)) {
    htmltools::tags$div(
      class = "phs-kpi-icon",
      bsicons::bs_icon(x$icon, a11y = "deco")
    )
  }
  list(
    head = htmltools::tags$div(
      class = "phs-kpi-head",
      htmltools::tags$div(class = "phs-kpi-title", x$title),
      icon_ui
    ),
    subtitle = if (!is.null(x$subtitle)) {
      htmltools::tags$div(class = "phs-kpi-subtitle", x$subtitle)
    },
    tag = if (!is.null(x$tag)) {
      htmltools::tags$div(class = "phs-kpi-tag", x$tag)
    }
  )
}

# Assemble a KPI card from its value and pill slots. The card is a labelled
# group - the value, pill (which carries the direction word), subtitle and tag
# are read as its content. This a11y model is the same for both card types.
#
# `caption_slot` is the bounded disclosure of which filters shaped the
# number. It is the last child so it reads after the figure it qualifies,
# and it is absent on a card that reads no filter state.
build_kpi_card <- function(x, chrome, value_slot, pill_slot,
                           caption_slot = NULL) {
  htmltools::tags$div(
    class = "phs-kpi-card",
    role = "group",
    `aria-label` = paste("KPI:", x$title),
    chrome$head,
    htmltools::tags$div(
      class = "phs-kpi-figure",
      htmltools::tags$div(class = "phs-kpi-value", value_slot),
      pill_slot
    ),
    chrome$subtitle,
    chrome$tag,
    caption_slot
  )
}

#' @rdname materialise
#' @keywords internal
materialise.phs_kpi_data <- function(x, ns = shiny::NS(NULL),
                                     context = list(), ...) {
  kpi_id <- generate_content_id(
    context$page_index %||% 1L,
    context$section_index,
    "kpi",
    context$item_index %||% 1L
  )

  panel <- build_component_panel(x, kpi_id, ns, context)
  chrome <- build_kpi_chrome(x)

  namespaced_id <- ns(kpi_id)
  pill_out_id <- paste0(kpi_id, "_pill")

  # A numeric trend (a baseline) depends on the reactive value, so its pill is
  # rendered server-side. A string trend is static and can be built inline.
  reactive_pill <- is.numeric(x$trend)
  pill_slot <- if (reactive_pill) {
    shiny::uiOutput(ns(pill_out_id), inline = TRUE)
  } else if (!is.null(x$trend)) {
    build_kpi_pill_ui(
      build_kpi_trend(NULL, x$trend, x$trend_label, x$trend_val, x$format)
    )
  }

  value_slot <- htmltools::tagList(
    build_kpi_skeleton(namespaced_id),
    shiny::textOutput(namespaced_id, inline = TRUE)
  )

  # A card that reads filter state says so, because a headline figure
  # narrowed by a filter the reader cannot see is the shape most able to
  # mislead. The slot is there when anything can narrow the card, which
  # means the page and global filters it has not opted out of, or a
  # control panel of its own. A card nothing can narrow has no slot,
  # because a slot that never receives a value leaves its card marked
  # busy for the whole session.
  caption_id <- paste0(kpi_id, "_caption")
  caption_slot <- if (!is.null(x$filters) || !is.null(panel$panel_result)) {
    htmltools::tags$div(
      class = "phs-kpi-caption",
      shiny::uiOutput(ns(caption_id), inline = FALSE)
    )
  }

  kpi_card <- build_kpi_card(x, chrome, value_slot, pill_slot, caption_slot)

  ui <- if (!is.null(panel$panel_result)) {
    htmltools::tags$div(
      class = "phs-kpi-with-panel",
      panel$panel_result$ui,
      kpi_card
    )
  } else {
    kpi_card
  }

  # Server scaffolding (page_id stash, panel module, filtered-data reactive)
  # is delegated to build_data_component_server. This callback owns the
  # aggregation, formatting, and (when reactive) the trend pill.
  server_func <- build_data_component_server(
    x = x,
    component_id = kpi_id,
    context_comp = panel$context_comp,
    panel_result = panel$panel_result,
    caption_id = if (!is.null(caption_slot)) caption_id,
    caption_builder = build_kpi_filter_caption,
    render_body = function(input, output, session, get_data, set_page_ctx) {
      kpi_value <- shiny::reactive({
        set_page_ctx() # resolves phs_get_switch_value() to this KPI's page
        aggregate_column(get_data(), x$column, x$calc)
      })

      output[[kpi_id]] <- shiny::renderText(
        format_kpi_value(kpi_value(), x$format)
      )

      if (reactive_pill) {
        output[[pill_out_id]] <- shiny::renderUI({
          set_page_ctx()
          build_kpi_pill_ui(
            build_kpi_trend(
              kpi_value(), x$trend, x$trend_label,
              x$trend_val, x$format
            )
          )
        })
      }
    }
  )

  materialised(ui, server_func)
}

#' @rdname materialise
#' @keywords internal
materialise.phs_kpi_static <- function(x, ns = shiny::NS(NULL),
                                       context = list(), ...) {
  chrome <- build_kpi_chrome(x)

  # A numeric value is formatted; a pre-formatted string is shown as written
  # (and cannot drive a numeric trend, which the constructor guards).
  value_display <- if (is.numeric(x$value)) {
    format_kpi_value(x$value, x$format)
  } else {
    x$value
  }
  value_num <- if (is.numeric(x$value)) x$value else NA_real_

  pill_slot <- build_kpi_pill_ui(
    build_kpi_trend(value_num, x$trend, x$trend_label, x$trend_val, x$format)
  )

  ui <- build_kpi_card(x, chrome, value_display, pill_slot)
  materialised(ui, NULL)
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

  # Component panel: inline controls scoped to this table only. Filters use
  # {component_id}_filter_* keys (isolated from page filters). Switches use
  # {component_id}_switch_* keys so two components on one page can hold a
  # switch with the same label without sharing a value.
  panel <- build_component_panel(x, table_id, ns, context)
  context_comp <- panel$context_comp
  panel_result <- panel$panel_result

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
    build_card(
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
        htmltools::div(
          class = "phs-table-body",
          table_skeleton(namespaced_id, x$data, x$page_length),
          build_table_output(namespaced_id)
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
      render_table(
        output = output,
        id = table_id,
        data_fn = get_data,
        options_fn = function(data) {
          build_dt_options(data, x$page_length, x$searchable)
        },
        server = x$server,
        set_ctx = set_page_ctx # resolves phs_get_switch_value() to this page
      )

      # CSV export: only registered when download = TRUE on the descriptor.
      if (isTRUE(x$download)) {
        output[[paste0(table_id, "_download")]] <- shiny::downloadHandler(
          filename = function() {
            paste0(
              export_file_stem(x$caption, fallback = "data"), "_",
              format(Sys.Date(), "%Y%m%d"), ".csv"
            )
          },
          content = function(file) {
            utils::write.csv(get_data(), file, row.names = FALSE)
          }
        )
      }
    }
  )

  materialised(card_ui, server_func)
}


# ==============================================================================
# phs_chart -> plotOutput / plotlyOutput in bslib::card
# ==============================================================================

# The data tab's table and its loading placeholder share one page length,
# so the placeholder reserves the rows the table will show.
.chart_data_page_length <- 10L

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

  # Component panel - inline controls scoped to this chart only (same helper
  # as phs_table and phs_kpi).
  panel <- build_component_panel(x, chart_id, ns, context)
  context_comp <- panel$context_comp
  panel_result <- panel$panel_result

  # The chart output placeholder is built through the chart-engine seam
  # (R/utils_chart.R), so no materialiser names a plotting backend directly.
  output_el <- build_chart_output(namespaced_id, x$engine, x$height)

  # Three rows of chart-card chrome, each with one job:
  #
  #   1. HEADER  - identity (title + subtitle) on the left, chart-level
  #                control panel filters on the right.
  #   2. ACTIONS - Chart/Data tabs on the left (tabbed charts only),
  #                download button(s) on the right.
  #   3. BODY    - the chart output (or Chart/Data tab panes when tabbed).
  #   4. FOOTER  - metadata.

  has_title <- !is.null(x$title) || !is.null(x$subtitle)
  is_tabbed <- isTRUE(x$show_data_tab)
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

  # Build the download buttons. The image control depends on the engine
  # (R/utils_chart.R): static charts download from the server, plotly charts
  # export in the browser.
  image_export_control <- if (isTRUE(x$download)) {
    build_chart_export_control(
      paste0(namespaced_id, "_download"),
      engine = x$engine,
      chart_output_id = ns(chart_id),
      file_stem = export_file_stem(x$title)
    )
  }
  download_buttons <- if (isTRUE(x$download)) {
    if (is_tabbed) {
      htmltools::tagList(
        htmltools::tags$div(
          id = paste0(namespaced_id, "_btn_image"),
          class = "phs-download-container",
          `data-phs-download-chart` = TRUE,
          image_export_control
        ),
        htmltools::tags$div(
          id = paste0(namespaced_id, "_btn_table"),
          # `phs-hidden` is a one-line class that owns `display: none`.
          # Keeps the visibility decision class-based (toggleable via
          # `toggleClass` in `phs-tab-download.js`) rather than inline.
          class = "phs-download-container phs-hidden",
          `data-phs-download-data` = TRUE,
          build_download_button(paste0(namespaced_id, "_download_table"),
            label = "Download table", icon_name = "download"
          )
        )
      )
    } else {
      image_export_control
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
        build_chart_skeleton(namespaced_id),
        output_el
      ),
      htmltools::tags$div(
        class = "tab-pane fade",
        id = tab_data_id,
        role = "tabpanel",
        `aria-labelledby` = paste0(tab_data_id, "_btn"),
        # Wrapping the data tab's table in the same container a
        # `phs_table` uses gives it the chrome and the width rules in
        # `_cards.scss`, so a wide table here scrolls within the card
        # rather than pushing the page sideways. The table engine owns
        # the scrolling box itself, which is what keeps the row count
        # and the pagination still while the table moves.
        htmltools::tags$div(
          class = "phs-table-body",
          table_skeleton(
            paste0(namespaced_id, "_data"), x$data, .chart_data_page_length
          ),
          build_table_output(paste0(namespaced_id, "_data"))
        )
      )
    )
  } else {
    htmltools::div(
      class = "phs-chart-output-wrapper",
      build_chart_skeleton(namespaced_id),
      output_el
    )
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
    build_card(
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
  # optional PNG/CSV download handlers.
  # A decorative chart declares alt_text = NA, which becomes an empty alt
  # attribute so assistive technology skips it rather than announcing "NA".
  chart_alt <- if (length(x$alt_text) == 1L && is.na(x$alt_text)) {
    ""
  } else {
    x$alt_text %||% ""
  }

  server_func <- build_data_component_server(
    x = x,
    component_id = chart_id,
    context_comp = context_comp,
    panel_result = panel_result,
    caption_id = chart_caption_id,
    render_body = function(input, output, session, get_data, set_page_ctx) {
      # Rendered through the chart-engine seam (R/utils_chart.R), which owns
      # the engine choice, the empty-data message, and the alt text.
      render_chart(
        output      = output,
        id          = chart_id,
        data_fn     = get_data,
        render_func = x$render_func,
        engine      = x$engine,
        alt_text    = chart_alt,
        set_ctx     = set_page_ctx # resolves phs_get_switch_value() to this page
      )

      # Data tab: shows the filtered data alongside the chart when show_data_tab = TRUE.
      if (isTRUE(x$show_data_tab)) {
        data_tab_id <- paste0(chart_id, "_data")
        render_table(
          output = output,
          id = data_tab_id,
          data_fn = get_data,
          options_fn = function(data) {
            build_dt_options(data, page_length = .chart_data_page_length)
          },
          server = FALSE,
          set_ctx = set_page_ctx
        )
      }

      if (isTRUE(x$download)) {
        # PNG download for static charts, written through the chart-engine
        # seam. Plotly charts export in the browser and need no handler.
        if (identical(x$engine, "plot")) {
          output[[paste0(chart_id, "_download")]] <- shiny::downloadHandler(
            filename = function() {
              paste0(
                export_file_stem(x$title), "_",
                format(Sys.Date(), "%Y%m%d"), ".png"
              )
            },
            content = function(file) {
              set_page_ctx() # render_func may invoke phs_get_switch_value()
              write_chart_png(file, x$render_func, get_data)
            }
          )
        }

        # CSV download for the data tab.
        if (isTRUE(x$show_data_tab)) {
          output[[paste0(chart_id, "_download_table")]] <- shiny::downloadHandler(
            filename = function() {
              paste0(
                export_file_stem(x$title, fallback = "chart_data"), "_",
                format(Sys.Date(), "%Y%m%d"), ".csv"
              )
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
  if (isTRUE(x$show_data_tab) && isTRUE(x$download)) {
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

  materialised(card_ui, server_func)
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
  ui <- htmltools::tags$div(
    class = "phs-text-block",
    render_markdown(md)
  )

  materialised(ui, NULL)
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
    record_filter_key(session, fkey, x$id, context)
    register_slot(
      fkey,
      type       = "flat",
      scope      = .infer_slot_scope(fkey, context),
      default    = x$selected,
      input_id   = ns(x$id),
      input_type = "tree-select",
      session    = session
    )
  }

  materialised(ui, server)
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
    record_filter_key(session, fkey, x$id, context)

    register_slot(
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
        # The browser is not trusted to send only a level this filter
        # declared, so a level outside `level_choices` is treated as no
        # change rather than looked up and used to rebuild the value list.
        if (!new_level %in% names(x$level_choices)) {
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

  materialised(ui, server)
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
    record_filter_key(session, fkey, x$id, context)
    # Range filter has two numeric inputs rather than a single one, so we
    # don't expose input_id/input_type for the generic dispatcher; reset
    # paths go through reset_single_filter().
    register_slot(
      fkey,
      type    = "range",
      scope   = .infer_slot_scope(fkey, context),
      default = c(x$min, x$max),
      session = session
    )
  }

  materialised(ui, server)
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
      # A cleared dateRangeInput sends NA for just the cleared side (e.g.
      # c(<date>, NA)). filter_range_val_cleared() catches this so it is
      # treated as "no filter" here, not passed to build_filter_spec().
      val <- input[[x$id]]
      if (is.null(val) || filter_range_val_cleared(x, val)) {
        return(NULL)
      }
      build_filter_spec(x, val)
    })
    record_filter_key(session, fkey, x$id, context)
    register_slot(
      fkey,
      type       = "range",
      scope      = .infer_slot_scope(fkey, context),
      default    = c(x$start, x$end),
      input_id   = ns(x$id),
      input_type = "daterange",
      session    = session
    )
  }

  materialised(ui, server)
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
    record_filter_key(session, fkey, x$id, context)
    # Custom slot: the descriptor owns the UI shape and reset semantics
    # (see x$reset_func / custom_filter_default_is_auto_handled), so no
    # generic input dispatcher is registered here.
    register_slot(
      fkey,
      type    = "custom",
      scope   = .infer_slot_scope(fkey, context),
      default = x$default_value,
      session = session
    )
  }

  materialised(ui, server)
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
    # read the current switch value via phs_get_switch_value(id).
    # The JS handler in phs-filter-panel.js fires
    #   Shiny.setInputValue("{ns(x$id)}", value, {priority: "event"})
    # when a btn-check radio changes.  Inside moduleServer(page_id, ...),
    # input[[x$id]] (bare) maps to the full HTML id ns(x$id), so they match.
    session$userData[[switch_key]] <- shiny::reactive({
      resolve_switch_value(x, input[[x$id]])
    })
    # Switches read from a JS-driven Shiny.setInputValue binding (see
    # phs-control-panel.js), so the generic update dispatcher doesn't apply.
    # The slot metadata is still useful for selection-listing / future
    # drill-down hooks.
    register_slot(
      switch_key,
      type    = "flat",
      scope   = .infer_slot_scope(switch_key, context),
      default = x$selected,
      session = session
    )
  }

  materialised(ui, server)
}
