#' Filter Application Utilities
#'
#' @description
#' Internal helper functions for applying page filters to data.
#' Used by tables, charts, and KPIs to automatically respect active filters.
#'
#' @name filter-utils
#' @keywords internal
NULL


#' Build the \code{session$userData} key for a filter
#'
#' @description
#' All filter values are stored on \code{session$userData} under a key of
#' the form \code{<prefix><id>}. The prefix encodes the scope:
#' \itemize{
#'   \item Page-scoped filters: \code{"<page_id>_filter_"}
#'   \item Component-scoped filters: \code{"<component_id>_filter_"}
#'   \item Global filters: \code{"global_filter_"}
#' }
#'
#' The control panel materialiser sets \code{context$filter_prefix} to the
#' resolved prefix so descendant filter materialisers don't have to recompute
#' it. When that context is missing (legacy callers, isolated tests) we fall
#' back to \code{<page_id>_filter_}, defaulting to \code{global_filter_}
#' if no \code{page_id} is set either.
#'
#' Centralising the format here means a future scope change (e.g. a new
#' \code{section_filter_} prefix) only edits one site.
#'
#' @param id Character. The filter id (without prefix).
#' @param context Materialise context list. Read keys: \code{filter_prefix},
#'   \code{page_id}.
#'
#' @return Character. The full \code{session$userData} key.
#' @keywords internal
make_filter_key <- function(id, context) {
  prefix <- context$filter_prefix %||%
    paste0(context$page_id %||% "global", "_filter_")
  paste0(prefix, id)
}


# Key for the per-session filter registry to live in session$userData.
.FILTER_REGISTRY_KEY <- ".phs_filter_registry"


#' Describe a filter's scope and owner from the materialise context
#'
#' @description
#' A filter belongs to exactly one scope, with page and component scopes
#' further owned by a specific page or component. Recording the owner is what
#' lets a page legitimately be called "global" without its filters being
#' mistaken for app-level ones.
#'
#' @param context The materialise context the filter was rendered with.
#'
#' @return \code{list(scope, owner)}. \code{owner} is \code{NA} for the
#'   global scope, which has only one owner by definition.
#' @keywords internal
filter_scope_owner <- function(context) {
  if (identical(context$filter_prefix, "global_filter_")) {
    return(list(scope = "global", owner = NA_character_))
  }
  if (identical(context$scope, "component") && !is.null(context$component_id)) {
    return(list(scope = "component", owner = context$component_id))
  }
  list(scope = "page", owner = context$page_id %||% NA_character_)
}


#' Record that a session key holds a filter's value reactive
#'
#' @description
#' Filter discovery: sibling keys such as \code{global_filter_descriptors}
#' share the prefix, and a page with id of \code{"global"} produces keys
#' indistinguishable from app-level ones. Registering each filter as it is
#' created makes a fixed and reliable system with no guessing.
#'
#' Called by every materialiser that writes a filter reactive, immediately
#' after the assignment.
#'
#' @param session Shiny session object.
#' @param key Character. The \code{session$userData} key holding the reactive.
#' @param id Character. The filter's bare id.
#' @param context The materialise context (used to derive scope and owner).
#'
#' @return Invisibly \code{key}.
#' @keywords internal
record_filter_key <- function(session, key, id, context) {
  if (is.null(session)) return(invisible(key))
  where <- filter_scope_owner(context)
  registry <- session$userData[[.FILTER_REGISTRY_KEY]]
  if (is.null(registry)) registry <- list()
  registry[[key]] <- list(
    id = id, key = key, scope = where$scope, owner = where$owner
  )
  session$userData[[.FILTER_REGISTRY_KEY]] <- registry
  invisible(key)
}


# Registry entries for one scope, optionally restricted to a single owner.
# Returns a named character vector of id -> key, in registration order.
registry_keys_for <- function(registry, scope, owner = NULL) {
  if (length(registry) == 0L) return(character(0))
  matches <- Filter(function(entry) {
    if (!identical(entry$scope, scope)) return(FALSE)
    if (is.null(owner)) return(TRUE)
    identical(entry$owner, owner)
  }, registry)
  if (length(matches) == 0L) return(character(0))
  stats::setNames(
    vapply(matches, function(e) e$key, character(1)),
    vapply(matches, function(e) e$id, character(1))
  )
}


#' Find filter keys in \code{session$userData} for a set of scopes
#'
#' @description
#' Single source of truth for "which filter keys are visible at this point?".
#' Used by \code{apply_page_filters()}, \code{apply_component_filters()},
#' and \code{build_component_filter_caption()} so they all see the same
#' set of keys and don't disagree ordering, scope rules, or deduplication.
#'
#' Returns a named character vector mapping bare filter id -> full
#' \code{session$userData} key. The mapping is deduplicated by id: if a
#' filter id appears in more than one scope (e.g. a page-scoped filter
#' shadows a global filter, or a component-scoped filter shadows the
#' page filter of the same name), the more-local scope wins.
#'
#' Scope precedence (most-local first, which is also the precedence order
#' for shadowing): \code{component} -> \code{page} -> \code{global}.
#'
#' Keys come from the per-session filter registry (see
#' \code{\link{record_filter_key}()}), not from scanning
#' \code{session$userData} for a prefix. Sibling entries such as
#' \code{global_filter_descriptors} are never candidates, and a page 
#' with id \code{"global"} keeps its own page scope rather than merging
#' with the app-level one.
#'
#' @param session Shiny session object.
#' @param scopes Character vector. Subset of \code{c("global", "page", "component")}.
#'   Order is irrelevant, precedence is fixed (component > page > global).
#' @param page_id Character or \code{NULL}. Required when \code{"page"} is in
#'   \code{scopes}.
#' @param component_id Character or \code{NULL}. Required when
#'   \code{"component"} is in \code{scopes}.
#'
#' @return Named character vector: names are bare filter ids, values are
#'   the full \code{session$userData} keys. Empty vector when nothing
#'   matches.
#' @keywords internal
find_filter_keys <- function(session,
                             scopes = c("global", "page", "component"),
                             page_id = NULL, component_id = NULL) {
  scopes <- match.arg(scopes, several.ok = TRUE)
  registry <- session$userData[[.FILTER_REGISTRY_KEY]]
  if (is.null(registry) || length(registry) == 0L) return(character(0))

  # Ask the registry scope by scope, most-local first, so that deduplication
  # below keeps the right entry per id. Because each entry records its owner,
  # a page where the id happens to be "global" is still its own page scope.
  candidates <- list()

  if ("component" %in% scopes && !is.null(component_id) && nzchar(component_id)) {
    candidates <- c(candidates,
                    list(registry_keys_for(registry, "component", component_id)))
  }
  if ("page" %in% scopes && !is.null(page_id) && nzchar(page_id)) {
    candidates <- c(candidates,
                    list(registry_keys_for(registry, "page", page_id)))
  }
  if ("global" %in% scopes) {
    candidates <- c(candidates, list(registry_keys_for(registry, "global")))
  }

  candidates <- Filter(function(x) length(x) > 0L, candidates)
  if (length(candidates) == 0L) return(character(0))

  combined <- unlist(candidates)

  # Dedup by id (= name): first occurrence wins, and because we appended
  # in most-local-first order, the most local scope keeps its slot.
  combined[!duplicated(names(combined))]
}


#' Build the server function for a filter-aware data component
#'
#' @description
#' Factory that returns the \code{function(input, output, session)} server
#' body shared by every data-rendering component (\code{phs_kpi},
#' \code{phs_table}, \code{phs_chart}). Each component used to inline the
#' same five-step scaffold:
#' \enumerate{
#'   \item Stash the page id on \code{session$userData} so
#'         \code{phs_get_data()} and \code{phs_get_active_filters()} can find it
#'         from \code{phs_custom()} server bodies on the same page.
#'   \item Run the component's inline control-panel module (when present),
#'         which registers the panel's filter / switch reactives.
#'   \item Build a filtered-data reactive via
#'         \code{make_filtered_reactive(x$data, x$filters, context_comp)}.
#'   \item Wire a filter-caption \code{renderUI} when the component opts
#'         into any filters and supplies a \code{caption_id}.
#'   \item Run the type-specific render body (DT::renderDT,
#'         plotly::renderPlotly, shiny::renderText, ...).
#' }
#' Steps 1 - 4 are identical across the three callers. This factory owns
#' them, and the caller supplies step 5 via the \code{render_body} callback.
#'
#' @param x The descriptor (\code{phs_kpi}, \code{phs_table}, \code{phs_chart}).
#'   Must carry \code{$data}, \code{$filters}, \code{$page_id} as relevant.
#' @param component_id Character. The bare component id (no namespace prefix)
#'   used to scope the inline panel module. Same id is passed to
#'   \code{shiny::moduleServer()}.
#' @param context_comp The materialise context list, augmented with
#'   \code{component_id} when an inline panel exists. Read keys: \code{page_id},
#'   \code{filter_descriptors}.
#' @param panel_result The materialised inline control panel (a
#'   \code{list(ui, server)}), or \code{NULL} when no panel is attached.
#' @param caption_id Character or \code{NULL}. Bare output id for the
#'   filter-state caption block. Pass \code{NULL} to skip caption wiring
#'   (used by KPIs which don't render a caption).
#' @param render_body Function with signature
#'   \code{function(input, output, session, get_data, set_page_ctx)}.
#'   \code{get_data} is either a reactive returning the filtered data frame,
#'   or \code{NULL} when the descriptor has no \code{$data} (e.g. plot-only
#'   chart). \code{set_page_ctx} is a zero-arg helper the callback must
#'   invoke at the top of every reactive (e.g. renderPlot / renderText)
#'   so that \code{\link{phs_get_switch_value}()} and
#'   \code{\link{phs_get_data}()} resolve to this component's own page.
#'
#' @return A \code{function(input, output, session)} ready to attach to the
#'   materialised result.
#' @keywords internal
build_data_component_server <- function(x,
                                        component_id,
                                        context_comp,
                                        panel_result,
                                        caption_id = NULL,
                                        render_body) {
  # Capture component's page id -
  # every reactive that runs for this component resolves the same
  # page_id regardless of which other components have since initialised.
  page_id <- context_comp$page_id

  function(input, output, session) {
    # `set_page_ctx()` writes this component's page id into
    # session$userData every time a reactive fires, so any user code
    # (chart render_funcs calling `phs_get_switch_value()`, custom server
    # functions calling `phs_get_data()`) sees the right page even
    # when components on other pages have initialised more recently.
    # Since Shiny is single-threaded, the write is always correct at
    # the moment user code runs.
    set_page_ctx <- function() {
      if (!is.null(session)) {
        session$userData[["phs_page_id"]] <- page_id
      }
    }
    # Initial write so phs_custom() init-time code on this page sees
    # the right value too.
    set_page_ctx()

    # Inline control panel: run in a nested module scoped to this component
    # so its inputs are namespaced under {parent_ns}/{component_id}.
    # session$userData is shared across module levels, so the panel's filter
    # reactives are visible to the outer page server.
    if (!is.null(panel_result) && !is.null(panel_result$server)) {
      shiny::moduleServer(component_id, panel_result$server)
    }

    # Filtered-data reactive. NULL when the descriptor opts out of data
    # (e.g. a chart whose render_func draws from a fixed source). The
    # factory inside make_filtered_reactive already handles
    # functions / data frames / NULL data inputs.
    get_data <- if (!is.null(x$data)) {
      make_filtered_reactive(x$data, x$filters, context_comp)(session)
    } else {
      NULL
    }

    # Filter caption: visible summary of which filters are active. Wired
    # here only when the caller passed both a caption slot id AND the
    # component opts into the filter system. The renderUI is forced to
    # update even when its tab is hidden so a freshly-revealed tab shows
    # the current state immediately.
    if (!is.null(caption_id) && !is.null(x$filters)) {
      # Component-scoped panel (when present) registers its descriptors
      # under <component_id>_filter_descriptors in session$userData via
      # materialise.phs_control_panel(scope = "component").
      comp_descs <- if (!is.null(context_comp$component_id)) {
        session$userData[[
          paste0(context_comp$component_id, "_filter_descriptors")
        ]]
      } else {
        NULL
      }
      caption_r <- build_component_filter_caption(
        session                      = session,
        page_id                      = context_comp$page_id,
        component_filters            = x$filters,
        filter_descriptors           = context_comp$filter_descriptors %||% list(),
        data_r                       = get_data,
        component_id                 = context_comp$component_id,
        component_filter_descriptors = comp_descs
      )
      output[[caption_id]] <- shiny::renderUI({ caption_r() })
      if (inherits(output, "shinyoutput")) {
        shiny::outputOptions(output, caption_id, suspendWhenHidden = FALSE)
      }
    }

    # Type-specific rendering: caller decides which renderXxx to use and
    # which output ids to populate. Receives the get_data reactive (may be
    # NULL for data-less components) and set_page_ctx() which the body
    # must call at the top of every reactive output so switch / get_data
    # lookups resolve to this component's own page.
    render_body(input, output, session, get_data, set_page_ctx)
  }
}


# ==============================================================================
# Filter descriptor predicates and spec construction
# ==============================================================================
# Pure helpers - no reactive context, no Shiny session. Safe to call
# from materialisers, tests, and the batch manager.
#
# `filter_is_no_filter()` and `filter_value_equals_default()` answer
# different questions and can disagree. Example: a select filter
# declared with `selected = 2025` is *not* a no-filter (rows are
# excluded) but the value still matches the descriptor's default, so
# the per-filter Clear button stays hidden.

# `TRUE` when the value would let every row through unchanged.
# Range / date-range filters report no-filter as soon as the value
# spans the full descriptor range, regardless of whether the user
# clicked Reset or dragged the handles to the extremes.
filter_is_no_filter <- function(filter, val) {
  if (inherits(filter, "phs_filter_select_scoped")) {
    # `val` is a list(level, value). The aggregate (`value == NULL`)
    # means "no row restriction"; any specific area selection restricts.
    if (is.null(val) || !is.list(val)) return(TRUE)
    return(is.null(val$value) || length(val$value) == 0L)
  }
  if (is.null(val) || length(val) == 0L) return(TRUE)

  if (inherits(filter, "phs_filter_select")) {
    # No-filter semantics for select filters: "every choice is selected"
    # for multi-select (no rows excluded). Whether the descriptor has an
    # all_option or not is irrelevant - the all_option is now a tree-branch 
    # label paired with the same set of children; 
    # branch-checked = all-children-checked, which evaluates the same way.
    #
    # Single-select cannot reach a no-filter state by design (the user
    # must always pick exactly one value, and there is no "all" leaf),
    # so returns FALSE for single-select. The Clear button still hides 
    # correctly..
    if (!isTRUE(filter$multiple)) return(FALSE)
    # Use the flat-leaf set so the comparison works for flat, grouped, and
    # tree-shaped choices uniformly. Without this the as.character() call
    # on a nested list produces unmatchable rubbish and "all selected"
    # never registers as no-filter for tree-shape descriptors.
    return(setequal(as.character(val), .flat_choice_leaves(filter$choices)))
  }
  if (inherits(filter, "phs_filter_range")) {
    return(val[1] <= filter$min && val[2] >= filter$max)
  }
  if (inherits(filter, "phs_filter_range_date")) {
    return(as.Date(val[1]) <= filter$start && as.Date(val[2]) >= filter$end)
  }
  if (inherits(filter, "phs_filter_custom")) {
    # No FALSE-as-default fallback: a phs_filter_custom whose default_value
    # is genuinely something other than FALSE (e.g. "" for a text input,
    # 0 for a numeric, c() for a multi-select) is at default only when
    # input identical to default_value. Filter authors who want FALSE-as-
    # default should declare it explicitly.
    return(identical(val, filter$default_value))
  }
  FALSE
}


# TRUE when the filter input value matches the descriptor's documented
# default - i.e. the value the user would land on after pressing Clear /
# Reset. Drives Clear-button visibility on a per-filter basis.
#
# The select-with-all-option case is the one that diverges from
# filter_is_no_filter: a non-sentinel `selected = ...` is the descriptor
# default for that filter, even though it does restrict the data. Range,
# date_range and custom share the no_filter semantics because their
# documented default IS the no-filter state by construction.
filter_value_equals_default <- function(filter, val) {
  if (inherits(filter, "phs_filter_select_scoped")) {
    if (is.null(val) || !is.list(val)) return(FALSE)
    same_level <- identical(as.character(val$level),
                            as.character(filter$selected_level))
    same_value <- identical(val$value, filter$selected_value)
    return(same_level && same_value)
  }
  if (inherits(filter, "phs_filter_select")) {
    default <- filter$selected
    if (is.null(default)) return(is.null(val) || length(val) == 0L)
    return(setequal(as.character(val), as.character(default)))
  }
  if (inherits(filter, "phs_filter_range")) {
    if (is.null(val) || length(val) != 2L) return(FALSE)
    default <- filter$value
    return(isTRUE(all.equal(val[1], default[1])) &&
           isTRUE(all.equal(val[2], default[2])))
  }
  if (inherits(filter, "phs_filter_range_date")) {
    if (is.null(val) || length(val) != 2L) return(FALSE)
    default <- filter$value
    return(identical(as.Date(val[1]), as.Date(default[1])) &&
           identical(as.Date(val[2]), as.Date(default[2])))
  }
  if (inherits(filter, "phs_filter_custom")) {
    return(identical(val, filter$default_value))
  }
  FALSE
}


# Walk a choice tree and return a value - depth map
value_depths <- function(choices, depth = 1L, acc = list()) {
  if (is.null(choices) || length(choices) == 0L) return(acc)
  if (!is.list(choices)) {
    for (v in as.character(choices)) acc[[v]] <- depth
    return(acc)
  }
  nms <- names(choices)
  for (i in seq_along(choices)) {
    el <- choices[[i]]
    is_named_branch <- !is.null(nms) && nzchar(nms[i])
    if (inherits(el, "phs_tree_group")) {
      acc <- value_depths(el$children, depth, acc)
    } else if (is.list(el) || (is_named_branch && is.atomic(el) && length(el) > 1L)) {
      # Branches: the branch label itself is selectable, so register
      # it at the current depth and walk children at depth + 1.
      if (is_named_branch) acc[[nms[i]]] <- depth
      acc <- value_depths(el, depth + 1L, acc)
    } else {
      key <- if (is_named_branch) nms[i] else as.character(el)
      acc[[key]] <- depth
    }
  }
  acc
}

# Keep only the deepest level present in `val`. Used by build_filter_spec()
# when multi_level is set. Unknown values (not in the choice tree) are
# kept verbatim so the filter can still fail loudly downstream rather
# than silently dropping them.
prune_to_single_level <- function(choices, val) {
  depths <- value_depths(choices)
  vchars <- as.character(val)
  levels <- vapply(vchars, function(v) {
    d <- depths[[v]]
    if (is.null(d)) NA_integer_ else as.integer(d)
  }, integer(1))
  if (all(is.na(levels))) return(val)
  target <- max(levels, na.rm = TRUE)
  keep <- is.na(levels) | levels == target
  val[keep]
}


# Build a filter spec, or NULL when the filter is not restricting rows
build_filter_spec <- function(filter, val) {
  if (filter_is_no_filter(filter, val)) return(NULL)

  if (inherits(filter, "phs_filter_select_scoped")) {
    # val is a list(level, value). When value is NULL the user has picked
    # the aggregate ("All ..."); filter_is_no_filter has already caught
    # that case so we know value is non-NULL here.
    #
    # The `column` field of the spec varies by mode so apply_single_filter
    # knows what to match the selection against:
    #
    #   records mode: `by_level = c(level_label -> column_in_data)` --
    #                  filter `df[[col]] %in% value$value`.
    #   lookup  mode: `list(level, value)` -- two-column long-format
    #                  match `df[[level]] == val$level & df[[value]] %in% val$value`.
    #
    # Synthesised top_level entries never reach here (their value is
    # always NULL so filter_is_no_filter short-circuits above).
    column_spec <- if (identical(filter$mode, "lookup")) {
      list(level = filter$level_column, value = filter$value_column)
    } else {
      list(by_level = filter$levels)
    }
    return(list(
      id       = filter$id,
      column   = column_spec,
      operator = "scoped",
      value    = list(level = val$level, value = val$value)
    ))
  }
  if (inherits(filter, "phs_filter_select")) {
    # multi_level normalisation - defensive only. The client-side
    # handler in phs-select-input.js clears wrong-level checkboxes
    # before the change event commits, but if a malformed payload
    # ever reached here we'd otherwise emit a spec that mixes levels
    # (the very thing multi_level is meant to prevent). Walk the
    # descriptor's choice tree, classify each submitted value by
    # depth, and keep only the values at the deepest level present.
    if (isTRUE(filter$multi_level) && isTRUE(filter$multiple) &&
        length(val) > 1L) {
      val <- prune_to_single_level(filter$choices, val)
      if (length(val) == 0L) return(NULL)
    }
    list(id = filter$id, column = filter$column,
         operator = if (filter$multiple) "%in%" else "==", value = val)
  } else if (inherits(filter, "phs_filter_range")) {
    list(id = filter$id, column = filter$column, operator = "between", value = val)
  } else if (inherits(filter, "phs_filter_range_date")) {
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
  if (inherits(filter, "phs_filter_select_scoped")) {
    return(list(level = filter$selected_level, value = filter$selected_value))
  }
  if (inherits(filter, "phs_filter_select"))     return(filter$selected)
  if (inherits(filter, "phs_filter_range"))      return(filter$value)
  if (inherits(filter, "phs_filter_range_date")) return(filter$value)
  if (inherits(filter, "phs_filter_custom"))     return(filter$default_value %||% FALSE)
  NULL
}


# S3 generic returning the input ids a filter watches.
#
# Single source of truth for the question "when this filter changes,
# which Shiny inputs fire?".
#
# Method contract: return a character vector of bare input ids (no
# namespace prefix - the caller scopes them via the moduleServer
# namespace). Simple filters return a single id, compound filters
# (range, scoped) return the ids of each sub-control.
#
# Adding a new filter class with compound inputs is now a single
# method, not a new branch in every observer.
filter_input_ids <- function(filter) UseMethod("filter_input_ids")

#' @keywords internal
filter_input_ids.default <- function(filter) filter$id

#' @keywords internal
filter_input_ids.phs_filter_range <- function(filter) {
  c(paste0(filter$id, "_min"), paste0(filter$id, "_max"))
}

#' @keywords internal
filter_input_ids.phs_filter_select_scoped <- function(filter) {
  c(paste0(filter$id, "_level"), paste0(filter$id, "_value"))
}


# Read the current raw input value for a filter, accounting for type-shape:
# - phs_filter_range stores as two inputs: <id>_min and <id>_max
# - phs_filter_select_scoped stores as <id>_level + <id>_value
# - all other filters store under their bare id
# Returns NULL when the filter has no current value.
read_filter_input <- function(input, filter) {
  fid <- filter$id
  if (inherits(filter, "phs_filter_select_scoped")) {
    lvl_raw <- input[[paste0(fid, "_level")]]
    lvl <- if (length(lvl_raw) == 0L) filter$selected_level
           else as.character(lvl_raw[[1L]])
    if (!nzchar(lvl)) lvl <- filter$selected_level
    raw_value <- input[[paste0(fid, "_value")]]
    sel_value <- if (length(raw_value) == 0L) {
      NULL
    } else if (length(raw_value) == 1L &&
               (identical(as.character(raw_value[[1L]]), "") ||
                identical(as.character(raw_value[[1L]]),
                          as.character(filter$all_label)))) {
      NULL  # aggregate (`all_label`) maps to the no-filter state
    } else {
      as.character(raw_value)
    }
    list(level = lvl, value = sel_value)
  } else if (inherits(filter, "phs_filter_range")) {
    c(input[[paste0(fid, "_min")]], input[[paste0(fid, "_max")]])
  } else {
    input[[fid]]
  }
}


# Reset a single filter input to its default (or a supplied value).
# IDs are bare inside moduleServer - no namespace prefix needed.
reset_single_filter <- function(session, filter, val = NULL) {
  fid <- filter$id
  if (is.null(val)) val <- get_default_input_value(filter)

  if (inherits(filter, "phs_filter_select_scoped")) {
    # Reset both sub-controls. The level update triggers the value
    # re-render via materialise's observer, which (with include_all =
    # TRUE) leaves the aggregate selected automatically.
    lvl       <- val$level %||% filter$selected_level
    sel_value <- val$value
    session$sendInputMessage(paste0(fid, "_level"),
                             list(value = list(as.character(lvl))))
    if (!is.null(sel_value)) {
      session$sendInputMessage(paste0(fid, "_value"),
                               list(value = list(as.character(sel_value))))
    } else {
      session$sendInputMessage(paste0(fid, "_value"), list(value = list()))
    }
    return(invisible(NULL))
  }
  if (inherits(filter, "phs_filter_select")) {
    # All select filters render via the .phs-tree-select custom binding
    # (regardless of choices shape - flat / grouped / tree all unify on it).
    # The binding expects a JSON array under `value`; NULL means no value.
    reset_val <- if (is.null(val) || length(val) == 0L) list() else as.list(as.character(val))
    session$sendInputMessage(fid, list(value = reset_val))
  } else if (inherits(filter, "phs_filter_range")) {
    shiny::updateNumericInput(session, paste0(fid, "_min"), value = val[1])
    shiny::updateNumericInput(session, paste0(fid, "_max"), value = val[2])
  } else if (inherits(filter, "phs_filter_range_date")) {
    shiny::updateDateRangeInput(session, fid, start = val[1], end = val[2])
  } else if (inherits(filter, "phs_filter_custom")) {
    reset_phs_filter_custom(session, filter, val)
  }
}


# Reset a phs_filter_custom input to a value. Two paths:
#
#   1. Declare an explicit reset_func
#   2. Fall back to a type-shape heuristic that handles the
#      common cases:
#         logical scalar   -> updateCheckboxInput
#         numeric          -> updateNumericInput (first element)
#         character scalar -> updateTextInput
#         character vector -> updateSelectInput(selected = ...)
#
# When the heuristic cannot match (e.g. a Date / POSIXct / factor / list
# default), the materialise.phs_filter_custom server emits a one-time
# warning at startup pointing the consumer at reset_func; this function
# silently returns without resetting in that case (matches historical
# behaviour for unrecognised types).
reset_phs_filter_custom <- function(session, filter, val) {
  fid <- filter$id

  if (is.function(filter$reset_func)) {
    filter$reset_func(session, val)
    return(invisible(NULL))
  }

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
  # else: silent - the materialise-time warning has already fired.

  invisible(NULL)
}


# Decide whether a phs_filter_custom's default_value can be auto-handled
custom_filter_default_is_auto_handled <- function(default_value) {
  if (is.null(default_value)) return(TRUE)        # falls back to FALSE
  if (is.logical(default_value) && length(default_value) == 1L) return(TRUE)
  if (is.numeric(default_value)) return(TRUE)
  if (is.character(default_value)) return(TRUE)   # scalar OR vector
  FALSE
}


# Extract the raw input value from a filter spec (or the descriptor default).
# Used by init observers in materialise_filters.R to restore global filter
# inputs when the user navigates to a page.
spec_to_input_value <- function(spec, filter) {
  if (is.null(spec)) return(get_default_input_value(filter))
  switch(class(filter)[1],
    phs_filter_select     = spec$value,
    phs_filter_range      = spec$value,
    phs_filter_range_date = spec$value,
    phs_filter_custom     = spec$value,
    get_default_input_value(filter)
  )
}


#' Apply Page Filters to Data
#'
#' @description
#' Applies all active filters to a dataframe in scope order: global filters
#' first, then page-level filters (AND logic). Used internally by
#' \code{phs_table()}, \code{phs_chart()}, and \code{phs_kpi()} to
#' automatically filter data based on filter state.
#'
#' @param df Data frame to filter.
#' @param session Shiny session object.
#' @param filters Character vector of filter IDs to apply, or \code{NULL}
#'   to apply all filters. Default: \code{NULL} (all filters).
#' @param page_id Character. The page ID to scope filter reads. If \code{NULL},
#'   uses global filter scope (backward compatibility). Default: \code{NULL}.
#'
#' @return Filtered data frame.
#'
#' @keywords internal
apply_page_filters <- function(df, session, filters = NULL, page_id = NULL) {
  if (is.null(df) || !is.data.frame(df)) return(df)
  if (nrow(df) == 0L)                    return(df)

  # Source-of-truth scope walk: global + page, deduplicated by id so a
  # page-scoped filter shadows a like-named global filter rather than
  # both being applied. When `filters` is NULL all visible ids participate;
  # otherwise the intersection with the requested set is taken.
  key_map <- find_filter_keys(session,
                              scopes  = c("global", "page"),
                              page_id = page_id)
  if (length(key_map) == 0L) return(df)

  if (!is.null(filters)) {
    key_map <- key_map[names(key_map) %in% filters]
    if (length(key_map) == 0L) return(df)
  }

  # Apply each filter sequentially (additive AND logic).
  for (key in key_map) {
    filter_reactive <- session$userData[[key]]

    filter_spec <- tryCatch(
      filter_reactive(),
      error = function(e) {
        warning(
          sprintf("Failed to get filter value for '%s': %s", key, e$message),
          call. = FALSE
        )
        NULL
      }
    )

    if (is.null(filter_spec)) next

    df <- tryCatch(
      apply_single_filter(df, filter_spec),
      error = function(e) {
        warning(
          sprintf(
            "Filter '%s' not applied to component \u2014 column '%s' not in dataset: %s",
            filter_spec$id,
            filter_spec$column %||% "(unknown)",
            e$message
          ),
          call. = FALSE
        )
        df  # Return unfiltered rather than crashing
      }
    )
  }

  df
}


#' Apply Single Filter to Data
#'
#' @description
#' Applies a single filter specification to a dataframe.
#' Handles different filter operators (==, %in%, between, etc.).
#'
#' @param df Data frame to filter.
#' @param filter_spec List with elements:
#'   \code{id} (filter ID),
#'   \code{column} (column name),
#'   \code{operator} (filter operator),
#'   \code{value} (filter value).
#'
#' @return Filtered data frame.
#'
#' @keywords internal
apply_single_filter <- function(df, filter_spec) {
  column <- filter_spec$column
  operator <- filter_spec$operator
  value <- filter_spec$value

  # Custom and scoped filters manage their own column logic (custom may
  # have no column at all; scoped uses a list of two columns).
  if (!operator %in% c("custom", "scoped")) {
    if (is.null(column) || !column %in% names(df)) {
      stop(
        sprintf(
          "Column '%s' not found in data. Available columns: %s",
          column %||% "(NULL)",
          paste(names(df), collapse = ", ")
        ),
        call. = FALSE
      )
    }
  }

  # Dispatch on operator. Equality (`==`) drops NA rows so app producers
  # don't have to handle them per-component; membership (`%in%`) lets
  # NA flow through because `NA %in% x` is `FALSE`.
  switch(
    operator,

    # Equality (single value)
    "==" = {
      mask <- !is.na(df[[column]]) & df[[column]] == value
      df[mask, , drop = FALSE]
    },

    # Membership (multiple values)
    "%in%" = {
      if (length(value) == 0) {
        return(df[FALSE, , drop = FALSE])  # No values selected = empty result
      }
      df[df[[column]] %in% value, , drop = FALSE]
    },

    # Numeric range
    "between" = {
      if (length(value) != 2) {
        stop("'between' operator requires value of length 2", call. = FALSE)
      }
      mask <- !is.na(df[[column]]) &
        df[[column]] >= value[1] & df[[column]] <= value[2]
      df[mask, , drop = FALSE]
    },

    # Date range
    "date_between" = {
      if (length(value) != 2) {
        stop("'date_between' operator requires value of length 2", call. = FALSE)
      }
      col_dates <- as.Date(df[[column]])
      val_dates <- as.Date(value)
      mask <- !is.na(col_dates) &
        col_dates >= val_dates[1] & col_dates <= val_dates[2]
      df[mask, , drop = FALSE]
    },

    # Custom filter function
    "custom" = {
      if (!is.function(filter_spec$filter_func)) {
        stop("Custom filter must provide filter_func", call. = FALSE)
      }
      filter_spec$filter_func(df, value)
    },

    # Scoped (level + value). Two filter application strategies depending
    # on the column-spec shape:
    #
    #   * `column$by_level` (record mode): pick the column for the
    #     selected level and match values against it directly.
    #   * `column$level` + `column$value` (lookup mode): two-column
    #     long-format match.
    #
    # In both shapes a value of NULL is "no row restriction".
    "scoped" = {
      if (!is.null(column$by_level)) {
        # records mode
        apply_col <- column$by_level[[value$level]]
        if (is.null(apply_col) || !apply_col %in% names(df)) {
          stop(sprintf(
            paste0("phs_filter_select_scoped: data must contain column ",
                   "`%s` to apply this filter at level `%s`"),
            apply_col %||% "(NULL)", value$level
          ), call. = FALSE)
        }
        mask <- !is.na(df[[apply_col]]) & df[[apply_col]] %in% value$value
      } else {
        # lookup mode
        lvl_col <- column$level
        val_col <- column$value
        if (is.null(lvl_col) || is.null(val_col) ||
            !lvl_col %in% names(df) || !val_col %in% names(df)) {
          stop(sprintf(
            paste0("phs_filter_select_scoped: data must contain both `%s` ",
                   "and `%s` columns to apply this filter"),
            lvl_col %||% "(NULL)", val_col %||% "(NULL)"
          ), call. = FALSE)
        }
        mask <- !is.na(df[[lvl_col]]) & df[[lvl_col]] == value$level
        if (!is.null(value$value)) {
          mask <- mask & !is.na(df[[val_col]]) & df[[val_col]] %in% value$value
        }
      }
      df[mask, , drop = FALSE]
    },

    # Unknown operator
    stop(
      sprintf("Unknown filter operator: '%s'", operator),
      call. = FALSE
    )
  )
}


#' Get active filter values
#'
#' @description
#' Retrieves current values of all active filters for a page.
#' Returns both global-scope and page-scope active filter values.
#' Useful for custom server logic that needs to access filter state.
#'
#' @param session Shiny session object.
#' @param page_id Character or \code{NULL}. The page ID to scope filter reads.
#'   If \code{NULL}, returns only global-scope filters. Default: \code{NULL}.
#'
#' @return Named list of filter values (filter ID -> value).
#'
#' @examples
#' \dontrun{
#' # In server function
#' server <- function(input, output, session) {
#'   active_filters <- phs_get_active_filters(session, page_id = "summary")
#'   # active_filters = list(board = "NHS Lothian", year_range = c(2021, 2023))
#' }
#' }
#'
#' @family filter-access
#' @export
phs_get_active_filters <- function(session, page_id = NULL) {
  all_keys <- names(session$userData)

  # Always include global-scope filters
  filter_keys <- grep("^global_filter_", all_keys, value = TRUE)

  # Also include page-scope filters when page_id is supplied
  if (!is.null(page_id)) {
    page_keys   <- grep(paste0("^", page_id, "_filter_"), all_keys, value = TRUE)
    filter_keys <- c(filter_keys, page_keys)
  }

  filters <- list()
  for (key in filter_keys) {
    filter_reactive <- session$userData[[key]]

    if (is.function(filter_reactive)) {
      filter_spec <- tryCatch(
        filter_reactive(),
        error = function(e) NULL
      )

      if (!is.null(filter_spec)) {
        filters[[filter_spec$id]] <- filter_spec$value
      }
    }
  }

  filters
}




#' Get All Active Filter Keys (All Scopes)
#'
#' @description
#' Returns the \code{session$userData} keys for all active filters in scope
#' order: global -> page -> section. Used by filter bars to collect parent-scope
#' context when building modal header summaries.
#'
#' @param session Shiny session object.
#' @param page_id Character. The current page ID.
#' @param section_id Character or \code{NULL}. The current section ID.
#'   If \code{NULL}, section-scope keys are excluded.
#'
#' @return Character vector of \code{session$userData} keys.
#'
#' @keywords internal
get_all_active_filters <- function(session, page_id, section_id = NULL) {
  all_keys <- names(session$userData)

  global_keys <- grep("^global_filter_", all_keys, value = TRUE)
  page_keys   <- grep(paste0("^", page_id, "_filter_"), all_keys, value = TRUE)

  section_keys <- if (!is.null(section_id)) {
    grep(
      paste0("^", page_id, "_", section_id, "_filter_"),
      all_keys,
      value = TRUE
    )
  } else {
    character(0)
  }

  c(global_keys, page_keys, section_keys)
}


#' Apply Component-Level Filters to Data
#'
#' @description
#' Applies filters from a component's own inline panel (scope = "component").
#' These filters are stored with a \code{{component_id}_filter_*} key prefix
#' in \code{session$userData}, keeping them isolated from page-level filters.
#' Called after \code{apply_page_filters()} so component filters compose
#' with (rather than replace) the page-level filter results.
#'
#' @param df Data frame to filter.
#' @param session Shiny session object.
#' @param component_id Character. The component's unique ID (e.g.
#'   \code{"comp_p1s1t1"}), used as the key prefix.
#'
#' @return Filtered data frame.
#'
#' @keywords internal
apply_component_filters <- function(df, session, component_id) {
  if (is.null(df) || !is.data.frame(df)) return(df)
  if (nrow(df) == 0L)                    return(df)

  key_map <- find_filter_keys(session,
                              scopes       = "component",
                              component_id = component_id)
  if (length(key_map) == 0L) return(df)

  for (key in key_map) {
    filter_reactive <- session$userData[[key]]

    filter_spec <- tryCatch(
      filter_reactive(),
      error = function(e) {
        warning(
          sprintf("Failed to read component filter '%s': %s", key, e$message),
          call. = FALSE
        )
        NULL
      }
    )
    if (is.null(filter_spec)) next

    df <- tryCatch(
      apply_single_filter(df, filter_spec),
      error = function(e) {
        warning(
          sprintf(
            "Component filter '%s' not applied \u2014 column '%s' not found: %s",
            filter_spec$id %||% key,
            filter_spec$column %||% "(unknown)",
            e$message
          ),
          call. = FALSE
        )
        df
      }
    )
  }

  df
}


#' Create a Filtered Data Reactive
#'
#' @description
#' Factory function that creates a Shiny reactive for filtered data.
#' Used by \code{materialise.phs_table()}, \code{materialise.phs_chart()},
#' and \code{materialise.phs_kpi_data()} to avoid code duplication.
#'
#' Applies filters in order: page/global filters first (controlled by the
#' \code{filters} argument), then component-level filters from the component's
#' own inline panel (when \code{context$component_id} is set).
#'
#' @param data Data frame or function returning a data frame.
#' @param filters \code{"all"} (apply all page filters), \code{NULL}
#'   (disable filtering), or character vector of specific filter IDs.
#' @param context Materialisation context containing \code{page_id} and
#'   optionally \code{component_id} (set when the component has an inline panel).
#'
#' @return A function that, when called inside a Shiny server with
#'   \code{session} available, returns a reactive expression yielding
#'   the filtered data frame.
#'
#' @keywords internal
make_filtered_reactive <- function(data, filters, context) {
  function(session) {
    shiny::reactive({
      df <- if (is.function(data)) data() else data

      # Apply page/global filters unless disabled
      if (!is.null(filters)) {
        filter_ids <- if (identical(filters, "all")) NULL else filters
        page_id    <- context$page_id
        df <- apply_page_filters(df, session, filters = filter_ids,
                                 page_id = page_id)
      }

      # Apply component-level filters (from inline panel, if present)
      if (!is.null(context$component_id)) {
        df <- apply_component_filters(df, session, context$component_id)
      }

      df
    })
  }
}


#' Get filtered data reactive for custom components
#'
#' @description
#' Returns a Shiny reactive expression providing data filtered by the active
#' page-level filters. Intended for use inside \code{phs_custom()} server
#' functions, allowing custom chart or table components to participate in the
#' same filter system as \code{phs_chart()}, \code{phs_table()}, and
#' \code{phs_kpi()}.
#'
#' The framework automatically writes the current page ID into
#' \code{session$userData[["phs_page_id"]]} from every chart, table, and KPI
#' server function, so \code{page_id} does not need to be supplied manually
#' in most cases.
#'
#' @param data Data frame or function returning a data frame. The base dataset
#'   to filter. Can be a reactive-style function (e.g. \code{function() { ... }}).
#' @param session Shiny session object (the \code{session} argument inside your
#'   \code{phs_custom()} server function).
#' @param filters \code{"all"} (default) to apply all active page filters,
#'   \code{NULL} to return data unfiltered, or a character vector of specific
#'   filter IDs to apply.
#' @param page_id Character or \code{NULL}. The page ID used to scope filter
#'   reads. If \code{NULL} (default), the value is read automatically from
#'   \code{session$userData[["phs_page_id"]]}.
#'
#' @return A Shiny reactive expression returning a filtered data frame. Call
#'   it with \code{data_r()} inside a render function.
#'
#' @examples
#' \dontrun{
#' # Inside phs_custom() - wire up a plotly chart to page filters
#' phs_custom(
#'   ui = function(ns) plotly::plotlyOutput(ns("my_chart")),
#'   server = function(input, output, session) {
#'     data_r <- phs_get_data(hospital_data, session)
#'     output$my_chart <- plotly::renderPlotly({
#'       plotly::plot_ly(data_r(), x = ~Date, y = ~Count,
#'                       type = "scatter", mode = "lines")
#'     })
#'   }
#' )
#'
#' # Apply only specific page filters
#' phs_custom(
#'   ui = function(ns) leaflet::leafletOutput(ns("map")),
#'   server = function(input, output, session) {
#'     data_r <- phs_get_data(geo_data, session, filters = c("board"))
#'     output$map <- leaflet::renderLeaflet({
#'       leaflet::leaflet(data_r()) |> leaflet::addTiles()
#'     })
#'   }
#' )
#' }
#'
#' @seealso \code{\link{phs_custom}()}, \code{\link{phs_get_active_filters}()}
#'
#' @family filter-access
#' @export
phs_get_data <- function(data, session, filters = "all", page_id = NULL) {
  if (is.null(page_id)) {
    page_id <- session$userData[["phs_page_id"]]
  }
  context <- list(page_id = page_id)
  make_filtered_reactive(data, filters, context)(session)
}


#' Read a switch control value
#'
#' @description
#' Reads the current value of a \code{\link{phs_switch}()} control from
#' within a reactive context, such as inside \code{render_func} of
#' \code{\link{phs_chart}()} or inside a \code{\link{phs_custom}()} server
#' function. The switch must have been declared in the same page's
#' \code{\link{phs_control_panel}()}.
#'
#' @param id Character. The switch ID (as passed to
#'   \code{\link{phs_switch}(id = ...)}).
#' @param default Value to return when the switch is not yet registered or
#'   carries no value. Strongly recommended for chart / KPI render
#'   functions: switch reactives can fire before the panel server has
#'   finished registering them on the first paint, and downstream code
#'   that assumes a scalar (e.g. \code{if (metric == "Rate")}) will fail
#'   with \code{argument is of length zero} on \code{NULL}. Supplying a
#'   \code{default} eliminates the race.
#' @param page_id Character or \code{NULL}. Explicit page id to look up.
#'   When \code{NULL} (the default) the function resolves to the page id
#'   the framework set for the current render context, falling back to
#'   the \code{"global_"} prefix. Pass this explicitly only when
#'   reaching across pages.
#' @param session Shiny session object. Defaults to the current reactive
#'   domain, so it can usually be omitted inside reactive expressions.
#'
#' @return The currently selected switch value, or \code{default} if the
#'   switch has not yet been registered or the value is not available.
#'
#' @examples
#' \dontrun{
#' # Inside a chart render function - read a "metric" switch
#' phs_chart(
#'   render_func = function(data) {
#'     # `default` removes the need for a trailing %||% and makes the
#'     # contract explicit at the call site.
#'     metric <- phs_get_switch_value("metric", default = "counts")
#'     col    <- if (metric == "counts") "Admissions" else "Rate"
#'     barplot(data[[col]])
#'   },
#'   data = hospital_data
#' )
#' }
#'
#' @seealso \code{\link{phs_switch}()}, \code{\link{phs_control_panel}()}
#'
#' @family filter-access
#' @export
phs_get_switch_value <- function(id,
                             default = NULL,
                             page_id = NULL,
                             session = shiny::getDefaultReactiveDomain()) {
  if (is.null(session)) {
    warning("phs_get_switch_value() called outside a reactive context",
            call. = FALSE)
    return(default)
  }
  if (is.null(page_id)) {
    page_id <- session$userData[["phs_page_id"]] %||% "global"
  }
  page_key   <- paste0(page_id, "_switch_", id)
  global_key <- paste0("global_switch_", id)

  rfn <- session$userData[[page_key]] %||% session$userData[[global_key]]
  val <- if (is.function(rfn)) rfn() else NULL
  if (is.null(val) || length(val) == 0L) default else val
}


#' Require non-empty data inside a reactive
#'
#' @description
#' Guards a render block against \code{NULL} / zero-row data. Renders a
#' user-facing message (via \code{\link[shiny]{validate}} /
#' \code{\link[shiny]{need}}) and stops further evaluation when the
#' guard fires. Centralises the empty-data model so chart / KPI / custom
#' render functions don't need their own guards.
#'
#' @param data A data frame, or \code{NULL}. Typically the result of
#'   calling a filtered-data reactive: \code{phs_require_data(get_data())}.
#' @param message Character. Message shown to the user when \code{data}
#'   is \code{NULL} or has zero rows. Defaults to a generic filter-aware
#'   message.
#'
#' @return Invisibly \code{TRUE} when data is non-empty. Otherwise the
#'   call short-circuits the surrounding reactive via
#'   \code{shiny::req(FALSE, cancelOutput = TRUE)} after registering the
#'   user-facing message, so no further code in the block runs.
#'
#' @examples
#' \dontrun{
#' phs_chart(
#'   data = my_data,
#'   render_func = function(data) {
#'     phs_require_data(data)  # exit cleanly if filtered to zero rows
#'     ggplot2::ggplot(data, ggplot2::aes(x, y)) + ggplot2::geom_line()
#'   }
#' )
#' }
#'
#' @seealso \code{\link{phs_chart}()}, \code{\link[shiny]{validate}}
#'
#' @family filter-access
#' @export
phs_require_data <- function(data,
                             message = "No data matches the current filters.") {
  shiny::validate(shiny::need(
    !is.null(data) && is.data.frame(data) && nrow(data) > 0L,
    message
  ))
  invisible(TRUE)
}


#' Build Filter Caption for Components
#'
#' @description
#' Generates a mandatory caption showing which filters are applied to a
#' specific data component (table, chart, or KPI). Displayed below the
#' component title to inform users how the data is being filtered.
#'
#' Covers global, page-scoped AND component-scoped active filters. If a
#' filter targets a column absent from this component's data, a "not
#' applied" disclosure is included (governance requirement - active
#' filters must always be disclosed).
#'
#' Filter ids are deduplicated across scopes via
#' \code{\link{find_filter_keys}()}: when the same id appears in more
#' than one scope (e.g. a page filter shadows a global filter of the
#' same name), the more-local scope wins. This eliminates the
#' historical "Year: ... | Year: ..." duplication bug.
#'
#' @param session Shiny session object.
#' @param page_id Character. The page ID.
#' @param component_filters \code{"all"}, \code{NULL}, or character vector
#'   of specific filter IDs applied to this component.
#' @param filter_descriptors List of filter descriptor objects (page-level).
#' @param data_r Optional reactive or function returning the current data frame.
#'   When provided, column-missing "not applied" disclosures are generated.
#'   Default: \code{NULL} (no column-missing checks).
#' @param component_id Character or \code{NULL}. When set, component-scoped
#'   filters under \code{<component_id>_filter_*} keys are included in the
#'   caption alongside global / page filters. Default: \code{NULL}.
#' @param component_filter_descriptors List or \code{NULL}. Descriptor
#'   objects for the component-scoped panel, used to look up labels for
#'   component-scoped filter ids. Default: \code{NULL}.
#'
#' @return A reactive that returns an HTML tag, or \code{NULL} if no
#'   caption is needed.
#'
#' @keywords internal
build_component_filter_caption <- function(session, page_id,
                                            component_filters,
                                            filter_descriptors,
                                            data_r = NULL,
                                            component_id = NULL,
                                            component_filter_descriptors = NULL) {
  shiny::reactive({
    if (is.null(component_filters)) return(NULL)

    # Collect in-scope userData keys via the helper. Deduplication
    # by id is done by find_filter_keys() (component > page > global
    # precedence) so the caption can never iterate the same filter
    # twice.
    key_map <- find_filter_keys(session,
                                scopes       = c("global", "page", "component"),
                                page_id      = page_id,
                                component_id = component_id)

    # Descriptor lookup:
    #   - Global descriptors:    read from session$userData$global_filter_descriptors,
    #                            set once by build_app_core. Visible to every page.
    #   - Page descriptors:      passed in via filter_descriptors. session$userData
    #                            is intentionally NOT used as a lookup source here
    #                            because it's shared across all page module sessions -
    #                            another page's panel server may have overwritten it
    #                            before this reactive runs.
    #   - Component descriptors: passed in via component_filter_descriptors so the
    #                            caption can label component-scoped filters with their
    #                            human-readable label rather than the bare id.
    global_descs    <- session$userData$global_filter_descriptors %||% list()
    component_descs <- component_filter_descriptors %||% list()
    all_descs       <- c(global_descs, filter_descriptors, component_descs)
    desc_map        <- if (length(all_descs) > 0L) {
      stats::setNames(all_descs,
                      vapply(all_descs, `[[`, character(1), "id"))
    } else {
      list()
    }

    all_filter_ids <- names(key_map)
    if (!identical(component_filters, "all")) {
      all_filter_ids <- intersect(all_filter_ids, component_filters)
    }
    if (length(all_filter_ids) == 0) return(NULL)

    data_cols <- if (!is.null(data_r)) {
      tryCatch(names(data_r()), error = function(e) NULL)
    } else {
      NULL
    }

    active_parts  <- character(0)
    skipped_parts <- character(0)

    for (filter_id in all_filter_ids) {
      key             <- key_map[[filter_id]]
      filter_reactive <- session$userData[[key]]
      if (!is.function(filter_reactive)) next

      spec <- tryCatch(filter_reactive(), error = function(e) NULL)
      if (is.null(spec)) next

      desc  <- desc_map[[filter_id]]
      label <- if (!is.null(desc)) desc$label else filter_id

      # Scoped filters carry a two-column shape (level + value) and a
      # list value; they need their own column-presence check and their
      # own caption-text formatter -- the generic %in% / as.character
      # paths produce length-2 logicals and unreadable coercion output.
      if (identical(spec$operator, "scoped")) {
        # The column-spec shape varies by mode:
        #   record mode  -> spec$column$by_level is a named vector of
        #                    columns - only the one for spec$value$level
        #                    is touched in the apply step.
        #   lookup  mode -> spec$column$level / spec$column$value - both
        #                    are required to apply.
        # The caption's "column absent" disclosure mirrors that.
        if (!is.null(data_cols)) {
          required_cols <- if (!is.null(spec$column$by_level)) {
            spec$column$by_level[[spec$value$level]]
          } else {
            c(spec$column$level, spec$column$value)
          }
          missing_cols <- setdiff(required_cols, data_cols)
          if (length(missing_cols) > 0L) {
            skipped_parts <- c(skipped_parts,
              sprintf('%s not applied \u2014 column "%s" absent from this dataset',
                      label, missing_cols[[1L]]))
            next
          }
        }
        # In records mode the level label is the level entry (the names
        # of the descriptor's `levels` map), in lookup mode it's the
        # value found in the level_column. Either way `spec$value$level`
        # is already the user-facing string.
        lvl_label <- spec$value$level
        value_text <- if (is.null(spec$value$value) ||
                          length(spec$value$value) == 0L) {
          if (!is.null(desc) && nzchar(desc$all_label %||% "")) desc$all_label
          else "All"
        } else {
          paste(sort(as.character(spec$value$value)), collapse = ", ")
        }
        active_parts <- c(active_parts,
                          sprintf("%s: %s (%s)", label, value_text, lvl_label))
        next
      }

      if (!is.null(data_cols) &&
          !is.null(spec$column) &&
          spec$operator != "custom" &&
          !spec$column %in% data_cols) {
        skipped_parts <- c(skipped_parts,
          sprintf('%s not applied \u2014 column "%s" absent from this dataset',
                  label, spec$column))
        next
      }

      val <- spec$value
      # Exhaustive - no truncation. Range / date values are joined with an
      # en-dash, list values sorted alphabetically for deterministic display.
      val_text <- if (length(val) == 2 &&
                      (inherits(val, "Date") || (is.numeric(val) &&
                       !identical(spec$operator, "%in%")))) {
        paste(val, collapse = " \u2013 ")
      } else {
        paste(sort(as.character(val)), collapse = ", ")
      }
      active_parts <- c(active_parts, paste0(label, ": ", val_text))
    }

    if (length(active_parts) == 0 && length(skipped_parts) == 0) return(NULL)

    caption_parts <- list()

    if (length(active_parts) > 0) {
      caption_text <- paste(active_parts, collapse = " | ")
      caption_parts <- c(caption_parts, list(
        htmltools::tags$span(
          class = "phs-filter-caption-active",
          bsicons::bs_icon("funnel"),
          paste0(" Filtered by: ", caption_text)
        )
      ))
    }

    if (length(skipped_parts) > 0) {
      for (msg in skipped_parts) {
        caption_parts <- c(caption_parts, list(
          htmltools::tags$span(
            class = "phs-filter-caption-skipped",
            bsicons::bs_icon("exclamation-triangle"),
            paste0(" ", msg)
          )
        ))
      }
    }

    htmltools::tags$div(
      class        = "phs-component-filter-caption",
      `aria-label` = paste(c(active_parts, skipped_parts), collapse = "; "),
      `aria-live`  = "polite",
      caption_parts
    )
  })
}


# ---------------------------------------------------------------------------
# Composition-time walker: does a page contain any data component whose
# `filters` argument would consume filter state? Used by materialise.phs_page
# to decide whether to warn when the user has suppressed the control panel
# (controls = FALSE) while global filters are declared at the app level.
#
# "Filtered" means the component's `filters` slot is the default `"all"` or a
# non-empty character vector. `filters = NULL` means the component opts out.
# Only leaf data components (phs_kpi / phs_table / phs_chart) carry filters;
# containers are walked recursively.
page_has_filtered_components <- function(node) {
  if (inherits(node, c("phs_kpi", "phs_table", "phs_chart"))) {
    f <- node$filters
    return(!is.null(f) && (identical(f, "all") || length(f) > 0))
  }
  children <- node$children %||% list()
  for (child in children) {
    if (page_has_filtered_components(child)) return(TRUE)
  }
  FALSE
}
