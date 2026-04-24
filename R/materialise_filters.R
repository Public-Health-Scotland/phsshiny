# materialise_filters.R — always-visible control panel materialisation
#
# Single rendering path: all inputs always visible.
# Chips are intentionally absent: the inputs themselves show current state.
# Batch mode: dynamic "Apply filters" button appears when changes are pending.
# Switches: phs_switch items render as segmented button-group controls and are
#           excluded from filter batch/reset logic.


# ==============================================================================
# Internal helpers
# ==============================================================================

# TRUE when the filter value represents "no filter" (all data passes through).
filter_is_at_default <- function(filter, val) {
  if (is.null(val) || length(val) == 0L) return(TRUE)

  if (inherits(filter, "phs_filter_select")) {
    if (!is.null(filter$all_option)) return(PHS_FILTER_ALL_SENTINEL %in% val)
    return(setequal(val, filter$selected))
  }
  if (inherits(filter, "phs_filter_range")) {
    return(val[1] <= filter$min && val[2] >= filter$max)
  }
  if (inherits(filter, "phs_filter_date_range")) {
    return(as.Date(val[1]) <= filter$start && as.Date(val[2]) >= filter$end)
  }
  if (inherits(filter, "phs_filter_custom")) {
    return(identical(val, filter$default_value) || identical(val, FALSE))
  }
  FALSE
}


# Build a filter spec, or NULL when the value is at the default state.
build_filter_spec <- function(filter, val) {
  if (filter_is_at_default(filter, val)) return(NULL)

  if (inherits(filter, "phs_filter_select")) {
    list(id = filter$id, column = filter$column,
         operator = if (filter$multiple) "%in%" else "==", value = val)
  } else if (inherits(filter, "phs_filter_range")) {
    list(id = filter$id, column = filter$column, operator = "between", value = val)
  } else if (inherits(filter, "phs_filter_date_range")) {
    if (length(val) != 2L) return(NULL)
    list(id = filter$id, column = filter$column, operator = "date_between", value = val)
  } else if (inherits(filter, "phs_filter_custom")) {
    list(id = filter$id, column = filter$column, operator = "custom",
         value = val, filter_func = filter$filter_func)
  } else {
    NULL
  }
}


# Get the descriptor's default input value.
get_default_input_value <- function(filter) {
  if (inherits(filter, "phs_filter_select"))     return(filter$selected)
  if (inherits(filter, "phs_filter_range"))      return(filter$value)
  if (inherits(filter, "phs_filter_date_range")) return(filter$value)
  if (inherits(filter, "phs_filter_custom"))     return(filter$default_value %||% FALSE)
  NULL
}


# Reset a single filter input to its default (or a supplied value).
# IDs are bare inside moduleServer — no namespace prefix needed.
reset_single_filter <- function(session, filter, val = NULL) {
  fid <- filter$id
  if (is.null(val)) val <- get_default_input_value(filter)

  if (inherits(filter, "phs_filter_select")) {
    # Tree-select uses the custom Shiny input binding; reset via sendInputMessage.
    # Values must be a JSON array so wrap in list(); NULL means no value.
    reset_val <- if (is.null(val) || length(val) == 0L) list() else as.list(as.character(val))
    session$sendInputMessage(fid, list(value = reset_val))
  } else if (inherits(filter, "phs_filter_range")) {
    shiny::updateNumericInput(session, paste0(fid, "_min"), value = val[1])
    shiny::updateNumericInput(session, paste0(fid, "_max"), value = val[2])
  } else if (inherits(filter, "phs_filter_date_range")) {
    shiny::updateDateRangeInput(session, fid, start = val[1], end = val[2])
  } else if (inherits(filter, "phs_filter_custom")) {
    dv <- val %||% filter$default_value %||% FALSE
    if (is.logical(dv) && length(dv) == 1L) {
      shiny::updateCheckboxInput(session, fid, value = dv)
    } else if (is.numeric(dv)) {
      shiny::updateNumericInput(session, fid, value = dv)
    } else if (is.character(dv) && length(dv) == 1L) {
      shiny::updateTextInput(session, fid, value = dv)
    } else if (is.character(dv)) {
      shiny::updateSelectInput(session, fid, selected = dv)
    }
  }
}


# ==============================================================================
# materialise.phs_control_panel — always-visible inputs + action buttons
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

  # ── Helper to wrap a filter item with a clear button ────────────────────────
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

  # ── Build input item tags (with optional wrappers) ───────────────────────────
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
  # No group labels in the panel — filters render as a flat inline list.
  input_items <- c(global_input_items, page_input_items)

  # ── Actions: Apply (batch) + Edit filters (optional) + Reset ────────────────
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
        `aria-label`         = "Edit filters — choose which filters to show",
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

  # ── Full UI ──────────────────────────────────────────────────────────────────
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

  # ── Server ───────────────────────────────────────────────────────────────────
  server <- function(input, output, session) {
    staged_rv       <- shiny::reactiveValues()
    added_rv        <- shiny::reactiveValues()
    last_applied_rv <- shiny::reactiveValues()

    for (f in page_filter_items) {
      last_applied_rv[[f$id]] <- get_default_input_value(f)
      if (batch_mode) staged_rv[[f$id]] <- NULL
    }
    for (f in global_filter_items) {
      last_applied_rv[[f$id]] <- get_default_input_value(f)
      if (batch_mode) staged_rv[[f$id]] <- NULL
    }
    for (f in page_filter_items) {
      if (isTRUE(f$optional)) added_rv[[f$id]] <- FALSE
    }

    # Run individual item servers (registers initial session$userData reactives).
    # NOTE: for global filter items, these servers write session$userData[["global_filter_*"]]
    # with a reactive reading from the local namespaced input. Those writes are
    # intentionally overridden below so the key always reads from global_filter_rv.
    for (srv in item_servers) srv(input, output, session)

    # ── Override session$userData for batch/optional page filters ──────────────
    for (f in page_filter_items) {
      local({
        filter <- f
        fid    <- filter$id
        fkey   <- paste0(filter_prefix, fid)
        is_opt <- isTRUE(filter$optional)

        if (batch_mode) {
          session$userData[[fkey]] <- shiny::reactive({
            if (is_opt && !isTRUE(added_rv[[fid]])) return(NULL)
            staged_rv[[fid]]
          })
        } else if (is_opt) {
          session$userData[[fkey]] <- shiny::reactive({
            if (!isTRUE(added_rv[[fid]])) return(NULL)
            if (inherits(filter, "phs_filter_range")) {
              build_filter_spec(filter, c(input[[paste0(fid, "_min")]],
                                          input[[paste0(fid, "_max")]]))
            } else {
              build_filter_spec(filter, input[[fid]])
            }
          })
        }
      })
    }

    # ── Re-establish session$userData for global filters ─────────────────────────
    # Individual filter servers (run above) overwrite session$userData[["global_filter_*"]]
    # with a reactive reading from the local namespaced input. Re-override here so
    # every page reads from the authoritative source:
    #   • instant mode → global_filter_rv (written by nav-gated write observers)
    #   • batch mode   → staged_rv (committed only on Apply; same semantics as page filters)
    if (length(global_filter_items) > 0) {
      for (f in global_filter_items) {
        local({
          fid  <- f$id
          fkey <- paste0("global_filter_", fid)
          if (batch_mode) {
            session$userData[[fkey]] <- shiny::reactive({ staged_rv[[fid]] })
          } else {
            session$userData[[fkey]] <- shiny::reactive({
              rv <- session$userData$global_filter_rv
              if (is.null(rv)) return(NULL)
              rv[[fid]]
            })
          }
        })
      }
    }

    # ── Global filter handling: nav-gated writes + restore on nav ──────────────
    # Each page has its own namespaced copies of the global filter inputs.
    # Instant mode:  the ACTIVE page writes to global_filter_rv on each input change.
    # Batch mode:    writes to global_filter_rv are deferred to Apply (same as page
    #                filters); staged_rv holds the uncommitted state for filtering.
    # Restore:       on navigation TO this page, inputs sync from global_filter_rv
    #                (committed state). In batch mode, staged_rv is also synced to
    #                the committed state so unapplied changes from the previous visit
    #                are discarded.
    for (f in global_filter_items) {
      local({
        filter  <- f
        fid     <- filter$id

        # Instant mode only: write directly to global_filter_rv on input change.
        # In batch mode, global filters are committed to global_filter_rv via Apply.
        if (!batch_mode) {
          if (inherits(filter, "phs_filter_range")) {
            shiny::observe({
              nav_rv <- session$userData$nav_rv
              if (is.null(nav_rv) || nav_rv() != page_id) return()
              rv <- session$userData$global_filter_rv
              if (is.null(rv)) return()
              rv[[fid]] <- build_filter_spec(
                filter, c(input[[paste0(fid, "_min")]], input[[paste0(fid, "_max")]])
              )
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
              rv[[fid]] <- build_filter_spec(filter, input[[fid]])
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

    # Store component-scoped filter descriptors in session$userData
    if (scope == "component") {
      comp_id <- context$component_id
      session$userData[[paste0(comp_id, "_filter_descriptors")]] <- page_filter_items
      session$userData[[paste0(comp_id, "_filter_ids")]] <-
        vapply(page_filter_items, `[[`, character(1), "id")
    }

    # ── Batch mode: Apply / unsaved indicator ──────────────────────────────────
    if (batch_mode) {
      shiny::observeEvent(input[["apply_filters"]], {
        for (f in page_filter_items) {
          if (isTRUE(f$optional) && !isTRUE(added_rv[[f$id]])) next
          val <- if (inherits(f, "phs_filter_range")) {
            c(input[[paste0(f$id, "_min")]], input[[paste0(f$id, "_max")]])
          } else {
            input[[f$id]]
          }
          staged_rv[[f$id]] <- build_filter_spec(f, val)
          last_applied_rv[[f$id]] <- val
        }
        # Commit global filter values to shared rv on Apply
        rv <- session$userData$global_filter_rv
        for (f in global_filter_items) {
          val <- if (inherits(f, "phs_filter_range")) {
            c(input[[paste0(f$id, "_min")]], input[[paste0(f$id, "_max")]])
          } else {
            input[[f$id]]
          }
          spec <- build_filter_spec(f, val)
          staged_rv[[f$id]]       <- spec
          last_applied_rv[[f$id]] <- val
          if (!is.null(rv)) rv[[f$id]] <- spec
        }
      }, ignoreNULL = TRUE)

      shiny::observe({
        all_filter_items <- c(page_filter_items, global_filter_items)
        has_unsaved <- any(vapply(all_filter_items, function(f) {
          if (isTRUE(f$optional) &&
              f$id %in% vapply(page_filter_items, `[[`, character(1), "id") &&
              !isTRUE(added_rv[[f$id]])) return(FALSE)
          current <- tryCatch({
            val <- if (inherits(f, "phs_filter_range")) {
              c(input[[paste0(f$id, "_min")]], input[[paste0(f$id, "_max")]])
            } else {
              input[[f$id]]
            }
            build_filter_spec(f, val)
          }, error = function(e) NULL)
          !identical(current, staged_rv[[f$id]])
        }, logical(1)))
        session$sendCustomMessage("phs_filter_apply", list(
          btn_id = ns("apply_filters"),
          show   = has_unsaved
        ))
      })
    }

    # ── Reset all filters ──────────────────────────────────────────────────────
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
          val <- if (inherits(f, "phs_filter_range")) {
            c(input[[paste0(f$id, "_min")]], input[[paste0(f$id, "_max")]])
          } else {
            input[[f$id]]
          }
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

    # ── Optional filter: toggle via "Edit filters" panel ──────────────────────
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

    # ── ARIA live announcer ────────────────────────────────────────────────────
    shiny::observe({
      parts <- character(0)
      for (f in filter_items) {
        if (isTRUE(f$optional) &&
            f$id %in% vapply(page_filter_items, `[[`, character(1), "id") &&
            !isTRUE(added_rv[[f$id]])) next
        val <- if (inherits(f, "phs_filter_range")) {
          c(input[[paste0(f$id, "_min")]], input[[paste0(f$id, "_max")]])
        } else {
          input[[f$id]]
        }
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

  fkey <- paste0(
    context$filter_prefix %||% paste0(context$page_id %||% "global", "_filter_"),
    x$id
  )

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

  fkey <- paste0(
    context$filter_prefix %||% paste0(context$page_id %||% "global", "_filter_"),
    x$id
  )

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

  fkey <- paste0(
    context$filter_prefix %||% paste0(context$page_id %||% "global", "_filter_"),
    x$id
  )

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

  fkey <- paste0(
    context$filter_prefix %||% paste0(context$page_id %||% "global", "_filter_"),
    x$id
  )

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
