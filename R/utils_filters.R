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
  if (is.null(session)) {
    return(invisible(key))
  }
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
  if (length(registry) == 0L) {
    return(character(0))
  }
  matches <- Filter(function(entry) {
    if (!identical(entry$scope, scope)) {
      return(FALSE)
    }
    if (is.null(owner)) {
      return(TRUE)
    }
    identical(entry$owner, owner)
  }, registry)
  if (length(matches) == 0L) {
    return(character(0))
  }
  stats::setNames(
    vapply(matches, function(e) e$key, character(1)),
    vapply(matches, function(e) e$id, character(1))
  )
}


#' Find filter keys in \code{session$userData} for a set of scopes
#'
#' @description
#' Single source of truth for "which filter keys are visible at this point?".
#' Used by \code{apply_page_filters()} and \code{apply_component_filters()}
#' so they both see the same set of keys and don't disagree on ordering,
#' scope rules, or deduplication.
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
  if (is.null(registry) || length(registry) == 0L) {
    return(character(0))
  }

  # Ask the registry scope by scope, most-local first, so that deduplication
  # below keeps the right entry per id. Because each entry records its owner,
  # a page where the id happens to be "global" is still its own page scope.
  candidates <- list()

  if ("component" %in% scopes && !is.null(component_id) && nzchar(component_id)) {
    candidates <- c(
      candidates,
      list(registry_keys_for(registry, "component", component_id))
    )
  }
  if ("page" %in% scopes && !is.null(page_id) && nzchar(page_id)) {
    candidates <- c(
      candidates,
      list(registry_keys_for(registry, "page", page_id))
    )
  }
  if ("global" %in% scopes) {
    candidates <- c(candidates, list(registry_keys_for(registry, "global")))
  }

  candidates <- Filter(function(x) length(x) > 0L, candidates)
  if (length(candidates) == 0L) {
    return(character(0))
  }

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
#' \code{phs_table}, \code{phs_chart}). It runs the same five steps for
#' each one:
#' \enumerate{
#'   \item Stash the page id on \code{session$userData} so
#'         \code{phs_get_data()} and \code{phs_get_active_filters()} can find it
#'         from \code{phs_custom()} server bodies on the same page.
#'   \item Run the component's inline control-panel module (when present),
#'         which registers the panel's filter / switch reactives.
#'   \item Build one filtered-data-and-outcomes bundle via
#'         \code{make_filtered_bundle(x$data, x$filters, context_comp)},
#'         then split it into a data reactive and an outcomes reactive so
#'         the render body and the caption are guaranteed to agree.
#'   \item Wire a filter-caption \code{renderUI} whenever the caller
#'         supplies a \code{caption_id}. The caption is an ordinary
#'         suspend-when-hidden output. It depends on the
#'         same bundle the renderer does, so a hidden page's data
#'         components (and their captions) simply do not recompute until
#'         shown.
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
#'   filter-state caption block. Pass it exactly when the UI holds that
#'   slot, and \code{NULL} otherwise. A slot with no value would keep its
#'   card marked busy, so every id passed here is always rendered.
#' @param caption_builder Function building the caption reactive, with the
#'   signature of \code{\link{build_component_filter_caption}()}. A KPI
#'   passes \code{\link{build_kpi_filter_caption}()} so its caption fits
#'   the bounded slot on the card. Both read the same outcome record
#'   through the same label lookup, so the wording cannot diverge.
#' @param export_kind \code{"chart"}, \code{"table"} or \code{NULL}. When set
#'   and the descriptor has \code{download = TRUE}, the component is
#'   registered with the download dialog (see \code{R/utils_export.R}).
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
                                        caption_builder =
                                          build_component_filter_caption,
                                        export_kind = NULL,
                                        render_body) {
  # Capture component's page id -
  # every reactive that runs for this component resolves the same
  # page_id regardless of which other components have since initialised.
  page_id <- context_comp$page_id

  function(input, output, session) {
    # `set_page_ctx()` records the page and, when the component has its own
    # panel, the component. This is called at the top of every reactive so
    # phs_get_switch_value() and phs_get_data() resolve to this component's
    # own page and, for data components with inline panels, this component's
    # switches instead of another component's.
    # Since Shiny is single-threaded, the write is always correct at the
    # moment user code runs.
    component_key <- context_comp$component_id
    set_page_ctx <- function() {
      if (!is.null(session)) {
        session$userData[["phs_page_id"]] <- page_id
        session$userData[["phs_component_id"]] <- component_key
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

    # One computation, two views: get_data and get_outcomes both come
    # from the same call, so a component's rendered data and its
    # "Filtered by" caption can never disagree with each other. NULL when
    # the descriptor opts out of data (e.g. a chart whose render_func
    # draws from a fixed source). The factory inside make_filtered_bundle
    # already handles functions / data frames / NULL data inputs.
    bundle <- if (!is.null(x$data)) {
      make_filtered_bundle(x$data, x$filters, context_comp)(session)
    } else {
      NULL
    }
    get_data <- if (!is.null(bundle)) shiny::reactive(bundle()$data) else NULL
    get_outcomes <- if (!is.null(bundle)) shiny::reactive(bundle()$outcomes) else NULL

    # The dialog's prepare step reads this component's data, drawing
    # function and filter outcomes from the export registry. A session is
    # required because registration is keyed by the session's own
    # namespacing function and its per-session userData store.
    if (!is.null(export_kind) && isTRUE(x$download) && !is.null(get_data) &&
      !is.null(session)) {
      register_component_export(
        x, export_kind, component_id, context_comp,
        get_data, get_outcomes, set_page_ctx,
        input, output, session
      )
    }

    # Filter caption: visible summary of which filters are active. The
    # slot is always given a value, even an empty one, because Shiny marks
    # an output as recalculating until its first value arrives and the
    # busy-state script keeps a card busy while any visible output in it
    # carries that mark, so a slot left unfilled would show its card as
    # busy for the whole session. The caption covers a component's own
    # panel as well as the page and global filters that reach it, so a
    # component narrowed only by its own panel still says so.
    if (!is.null(caption_id)) {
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
      caption_r <- caption_builder(
        session                      = session,
        filter_descriptors           = context_comp$filter_descriptors %||% list(),
        outcomes_r                   = get_outcomes,
        component_filter_descriptors = comp_descs,
        scope_labels                 = caption_scope_labels(
          context_comp$content_page_count %||% 2L, component_caption_noun(x)
        )
      )
      # The caption follows Shiny's default suspend-when-hidden
      # behaviour. It depends on the same bundle the renderer does, so it
      # only recomputes once its page becomes visible, same as any other
      # output. Forcing it to update while hidden would run the whole
      # filter pipeline for every table and chart on every page,
      # including pages nobody is looking at.
      output[[caption_id]] <- shiny::renderUI({
        caption_r()
      })
    }

    # Type-specific rendering: caller decides which renderXxx to use and
    # which output ids to populate. Receives the get_data reactive (may be
    # NULL for data-less components) and set_page_ctx() which the body
    # must call at the top of every reactive output so switch / get_data
    # lookups resolve to this component's own page.
    render_body(input, output, session, get_data, set_page_ctx)
  }
}


# The word a caption uses for the component itself.
component_caption_noun <- function(x) {
  if (inherits(x, "phs_chart")) {
    return("chart")
  }
  if (inherits(x, "phs_table")) {
    return("table")
  }
  "card"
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

# TRUE when `val` is a range / date-range value carrying a stray NA from
# a partially-cleared input - e.g. c(2020, NA) after clearing just the
# max numericInput box, or c(<date>, NA) from a cleared dateRangeInput
# side. filter_is_no_filter()'s own `val[1] <= min && val[2] >= max`
# comparison cannot short-circuit past an NA once the other side already
# evaluates TRUE (R only stops an `&&` test early when one side is
# false, and a true side paired with an unknown (NA) side leaves the
# result unknown too, so `TRUE && NA` is `NA`, not FALSE), which reaches `if
# (NA)` and errors - surfacing to the user as a session disconnect. Every
# site that reads a live range/date-range input directly (rather than
# going through build_filter_spec() only after checking this) should
# treat such a value as "no filter" (write/return NULL) rather than
# reaching build_filter_spec() with it. Only phs_filter_range /
# phs_filter_range_date can produce this shape - a cleared select or
# custom value is never a spurious per-side NA, and for phs_filter_custom
# in particular NA may be a legitimate value the escape hatch wants to
# keep.
filter_range_val_cleared <- function(filter, val) {
  inherits(filter, c("phs_filter_range", "phs_filter_range_date")) &&
    is.atomic(val) && length(val) > 0L && any(is.na(val))
}

# `TRUE` when the value would let every row through unchanged.
# Range / date-range filters report no-filter as soon as the value
# spans the full descriptor range, regardless of whether the user
# clicked Reset or dragged the handles to the extremes.
filter_is_no_filter <- function(filter, val) {
  if (inherits(filter, "phs_filter_select_scoped")) {
    # `val` is a list(level, value). The aggregate (`value == NULL`)
    # means "no row restriction"; any specific area selection restricts.
    if (is.null(val) || !is.list(val)) {
      return(TRUE)
    }
    return(is.null(val$value) || length(val$value) == 0L)
  }
  if (is.null(val) || length(val) == 0L) {
    return(TRUE)
  }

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
    if (!isTRUE(filter$multiple)) {
      return(FALSE)
    }
    # Use the flat-leaf set so the comparison works for flat, grouped, and
    # tree-shaped choices uniformly. Without this the as.character() call
    # on a nested list produces unmatchable rubbish and "all selected"
    # never registers as no-filter for tree-shape descriptors. The leaves
    # are computed once at construction and read here rather than
    # recomputed from `choices` on every call.
    return(setequal(as.character(val), filter$choice_leaves))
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
    if (is.null(val) || !is.list(val)) {
      return(FALSE)
    }
    same_level <- identical(
      as.character(val$level),
      as.character(filter$selected_level)
    )
    same_value <- identical(val$value, filter$selected_value)
    return(same_level && same_value)
  }
  if (inherits(filter, "phs_filter_select")) {
    default <- filter$selected
    if (is.null(default)) {
      return(is.null(val) || length(val) == 0L)
    }
    return(setequal(as.character(val), as.character(default)))
  }
  if (inherits(filter, "phs_filter_range")) {
    if (is.null(val) || length(val) != 2L) {
      return(FALSE)
    }
    default <- filter$value
    return(isTRUE(all.equal(val[1], default[1])) &&
      isTRUE(all.equal(val[2], default[2])))
  }
  if (inherits(filter, "phs_filter_range_date")) {
    if (is.null(val) || length(val) != 2L) {
      return(FALSE)
    }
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
  if (is.null(choices) || length(choices) == 0L) {
    return(acc)
  }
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
  if (all(is.na(levels))) {
    return(val)
  }
  target <- max(levels, na.rm = TRUE)
  keep <- is.na(levels) | levels == target
  val[keep]
}


#' Build a filter spec from a filter descriptor and input value
#'
#' @description
#' Internal helper that converts a filter descriptor and its current input
#' value into an `apply`-ready spec, or returns `NULL` when the filter is
#' not restricting rows.
#'
#' @param filter A filter descriptor (e.g., `phs_filter_select`).
#' @param val The current input value for the filter.
#'
#' @return A list with keys `id`, `column`, `operator`, and `value`
#'   (and `filter_func` for custom filters), or `NULL` if the filter
#'   is not active.
#' @keywords internal
build_filter_spec <- function(filter, val) {
  if (filter_is_no_filter(filter, val)) {
    return(NULL)
  }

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
      if (length(val) == 0L) {
        return(NULL)
      }
    }
    list(
      id = filter$id, column = filter$column,
      operator = if (filter$multiple) "%in%" else "==", value = val
    )
  } else if (inherits(filter, "phs_filter_range")) {
    list(id = filter$id, column = filter$column, operator = "between", value = val)
  } else if (inherits(filter, "phs_filter_range_date")) {
    if (length(val) != 2L) {
      return(NULL)
    }
    list(id = filter$id, column = filter$column, operator = "date_between", value = val)
  } else if (inherits(filter, "phs_filter_custom")) {
    list(
      id = filter$id, column = filter$column, operator = "custom",
      value = val, filter_func = filter$filter_func
    )
  } else {
    NULL
  }
}


# Get the descriptor's default input value.
get_default_input_value <- function(filter) {
  if (inherits(filter, "phs_filter_select_scoped")) {
    return(list(level = filter$selected_level, value = filter$selected_value))
  }
  if (inherits(filter, "phs_filter_select")) {
    return(filter$selected)
  }
  if (inherits(filter, "phs_filter_range")) {
    return(filter$value)
  }
  if (inherits(filter, "phs_filter_range_date")) {
    return(filter$value)
  }
  if (inherits(filter, "phs_filter_custom")) {
    return(filter$default_value %||% FALSE)
  }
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


#' Read a filter's current value from the inputs, validated
#'
#' @description
#' Reads the raw value the browser sent for \code{filter} and passes it
#' through \code{\link{validate_filter_input}()}, so nothing downstream
#' ever sees a value the descriptor could not have produced.
#'
#' @param input The module's \code{input} object.
#' @param filter A filter descriptor.
#' @return The cleaned value, or \code{NULL} for no selection.
#' @keywords internal
read_filter_input <- function(input, filter) {
  validate_filter_input(filter, read_filter_input_raw(input, filter))
}

#' Accept a browser-sent value only if the descriptor could have produced it
#'
#' @description
#' Values arrive from the browser and are not trusted. An S3 method per
#' filter class checks the value against what its descriptor declared: a
#' select keeps only declared choices, a range or date range is coerced to
#' its type and clamped to its bounds, a scoped filter keeps a known level
#' and known values. A cleared range side (\code{NA}) is kept, because the
#' callers already treat it as no filter. \code{phs_filter_custom()}
#' values pass through, since that filter's author owns \code{filter_func}.
#' Anything rejected is reported through \code{\link{dev_inform}()} and
#' becomes no selection, and a filter class with no registered method is
#' itself treated as a rejection rather than failing open.
#'
#' @param filter A filter descriptor.
#' @param val The raw value read from the inputs.
#' @return The cleaned value, or \code{NULL} for no selection.
#' @keywords internal
validate_filter_input <- function(filter, val) {
  if (is.null(val)) {
    return(NULL)
  }
  UseMethod("validate_filter_input")
}

# Report a value a filter's descriptor could not have produced, and treat
# it as no selection. Shared by every `validate_filter_input()` method so
# the message wording and the dev-mode id stay in one place.
reject_filter_input <- function(filter, why) {
  dev_inform(c(
    "!" = "Filter '{filter$id}' received a value it could not have produced.",
    "i" = why,
    "i" = "The value is treated as no selection."
  ), .id = paste0("phs_filter_input_", filter$id))
  NULL
}

#' @keywords internal
validate_filter_input.phs_filter_custom <- function(filter, val) val

#' @keywords internal
validate_filter_input.phs_filter_select_scoped <- function(filter, val) {
  # `phs_filter_select_scoped()` already folds `top_level` into
  # `level_choices`'s names at construction time, so it needs no
  # separate check here.
  levels <- names(filter$level_choices)
  lvl <- val$level
  if (is.null(lvl) || !lvl %in% levels) {
    reject_filter_input(filter, "The level is not one the filter declares.")
    lvl <- filter$selected_level
  }
  value <- val$value
  if (!is.null(value)) {
    allowed <- as.character(filter$level_choices[[lvl]])
    value <- as.character(value)
    kept <- value[value %in% allowed]
    if (length(kept) < length(value)) {
      reject_filter_input(filter, "A value is not one the level declares.")
    }
    value <- if (length(kept)) kept else NULL
  }
  list(level = lvl, value = value)
}

#' @keywords internal
validate_filter_input.phs_filter_select <- function(filter, val) {
  value <- as.character(val)
  # A zero-length value, or a single empty string on a single-select, is
  # plain absence of a choice rather than a bad shape - the browser
  # reports "nothing picked" that way, so it is quietly no selection
  # rather than a rejected value.
  empty_single <- !isTRUE(filter$multiple) && length(value) == 1L && !nzchar(value)
  if (length(value) == 0L || empty_single) {
    return(NULL)
  }

  leaves <- filter$choice_leaves
  kept <- value[value %in% leaves]
  if (length(kept) < length(value)) {
    reject_filter_input(filter, "A value is not one of the declared choices.")
  }
  if (!isTRUE(filter$multiple) && length(kept) != 1L) {
    return(reject_filter_input(filter, "A single-select filter takes exactly one value."))
  }
  if (length(kept)) kept else NULL
}

#' @keywords internal
validate_filter_input.phs_filter_range <- function(filter, val) {
  num <- suppressWarnings(as.numeric(val))
  if (length(num) != 2L || any(is.na(num) & !is.na(val))) {
    return(reject_filter_input(filter, "A range needs two numbers."))
  }
  num[!is.na(num)] <- pmin(pmax(num[!is.na(num)], filter$min), filter$max)
  num
}

#' @keywords internal
validate_filter_input.phs_filter_range_date <- function(filter, val) {
  dates <- tryCatch(as.Date(val), error = function(e) NULL)
  if (is.null(dates) || length(dates) != 2L ||
    any(is.na(dates) & !is.na(val))) {
    return(reject_filter_input(filter, "A date range needs two dates."))
  }
  keep <- !is.na(dates)
  dates[keep] <- pmin(pmax(dates[keep], filter$start), filter$end)
  dates
}

#' @keywords internal
validate_filter_input.default <- function(filter, val) {
  reject_filter_input(
    filter,
    "This filter class has no registered validate_filter_input() method."
  )
}

#' Resolve a switch's value to one of its declared choices
#'
#' @description
#' The browser can send any string. A value that is not one of the
#' switch's choices resolves to the declared default, so downstream
#' comparisons always meet a known value.
#'
#' @param x A \code{phs_switch} descriptor.
#' @param raw The raw value read from the input.
#' @return One of \code{x$choices}, or \code{x$selected} when \code{raw}
#'   is not a value the switch declares.
#' @keywords internal
resolve_switch_value <- function(x, raw) {
  choice_values <- if (is.null(names(x$choices))) x$choices else unname(x$choices)
  if (is.null(raw) || length(raw) != 1L || !raw %in% choice_values) {
    return(x$selected)
  }
  raw
}

# Read the current raw input value for a filter, accounting for type-shape:
# - phs_filter_range stores as two inputs: <id>_min and <id>_max
# - phs_filter_select_scoped stores as <id>_level + <id>_value
# - all other filters store under their bare id
# Returns NULL when the filter has no current value.
read_filter_input_raw <- function(input, filter) {
  fid <- filter$id
  if (inherits(filter, "phs_filter_select_scoped")) {
    lvl_raw <- input[[paste0(fid, "_level")]]
    lvl <- if (length(lvl_raw) == 0L) {
      filter$selected_level
    } else {
      as.character(lvl_raw[[1L]])
    }
    if (!nzchar(lvl)) lvl <- filter$selected_level
    raw_value <- input[[paste0(fid, "_value")]]
    sel_value <- if (length(raw_value) == 0L) {
      NULL
    } else if (length(raw_value) == 1L &&
      (identical(as.character(raw_value[[1L]]), "") ||
        identical(
          as.character(raw_value[[1L]]),
          as.character(filter$all_label)
        ))) {
      NULL # aggregate (`all_label`) maps to the no-filter state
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
    lvl <- val$level %||% filter$selected_level
    sel_value <- val$value
    session$sendInputMessage(
      paste0(fid, "_level"),
      list(value = list(as.character(lvl)))
    )
    if (!is.null(sel_value)) {
      session$sendInputMessage(
        paste0(fid, "_value"),
        list(value = list(as.character(sel_value)))
      )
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
  if (is.null(default_value)) {
    return(TRUE)
  } # falls back to FALSE
  if (is.logical(default_value) && length(default_value) == 1L) {
    return(TRUE)
  }
  if (is.numeric(default_value)) {
    return(TRUE)
  }
  if (is.character(default_value)) {
    return(TRUE)
  } # scalar OR vector
  FALSE
}


# Extract the raw input value from a filter spec (or the descriptor default).
# Used by init observers in materialise_filters.R to restore global filter
# inputs when the user navigates to a page.
spec_to_input_value <- function(spec, filter) {
  if (is.null(spec)) {
    return(get_default_input_value(filter))
  }
  switch(class(filter)[1],
    phs_filter_select     = spec$value,
    phs_filter_range      = spec$value,
    phs_filter_range_date = spec$value,
    phs_filter_custom     = spec$value,
    get_default_input_value(filter)
  )
}


#' Apply a set of filters and record what happened to each
#'
#' @description
#' The single apply loop shared by \code{\link{apply_page_filters}()} and
#' \code{\link{apply_component_filters}()}. Returns the filtered data
#' alongside a per-filter outcome record, so the user-facing disclosure is
#' derived from what actually happened rather than re-deriving its own
#' answer from a second pass over the data.
#'
#' Three outcomes, deliberately distinct:
#' \describe{
#'   \item{\code{applied}}{The filter narrowed the rows.}
#'   \item{\code{skipped}}{The column is absent from this dataset. Data is
#'     returned unfiltered. This is intentional - filters match across
#'     datasets by column name, and a dataset lacking the column is simply
#'     not narrowed by that filter.}
#'   \item{\code{failed}}{Reading the filter or applying it threw. Data is
#'     returned unfiltered, but this is a bug rather than a design, so it
#'     is disclosed differently and reported through
#'     \code{\link{dev_inform}()}.}
#' }
#'
#' @param df Data frame to filter.
#' @param session Shiny session (or a list with a \code{userData} member).
#' @param key_map Named character vector of \code{id -> userData key}, as
#'   returned by \code{\link{find_filter_keys}()}.
#'
#' @return \code{list(data = <data.frame>, outcomes = <list>)}. Each
#'   outcome is \code{list(id, spec, outcome, reason)}.
#'
#' @keywords internal
apply_filter_set <- function(df, session, key_map) {
  outcomes <- list()
  registry <- session$userData[[.FILTER_REGISTRY_KEY]] %||% list()

  record <- function(id, spec, outcome, reason = NULL) {
    # The caption groups filters by scope, and reads it here from the same
    # registry that decided which filters apply, so the two cannot differ.
    scope <- registry[[key_map[[id]]]]$scope %||% NA_character_
    list(id = id, spec = spec, outcome = outcome, reason = reason, scope = scope)
  }

  for (id in names(key_map)) {
    filter_reactive <- session$userData[[key_map[[id]]]]

    # A registered key whose value is not a reactive is not readable.
    # Nothing to apply and nothing to disclose.
    if (!is.function(filter_reactive)) next

    spec <- tryCatch(filter_reactive(), error = function(e) e)

    # shiny::req() / shiny::validate() raise a condition called
    # "shiny.silent.error" (Shiny's own marker for "this reactive isn't
    # ready yet", not a real problem), but R still files that condition
    # under the ordinary "error" class - so the generic check below would
    # otherwise misclassify completely normal Shiny control flow (e.g. a
    # filter reactive that isn't ready yet) as a bug. Treat it exactly
    # like a NULL spec: not restricting rows, no outcome recorded, data
    # left unfiltered by this filter. No dev_inform() either - this isn't
    # a failure to diagnose.
    if (inherits(spec, "shiny.silent.error")) next

    if (inherits(spec, "error")) {
      outcomes <- c(outcomes, list(record(
        id, NULL, "failed",
        sprintf("could not be read: %s", conditionMessage(spec))
      )))
      # Passed as a cli value ("{msg}"), not spliced into the template -
      # see dev_inform(). Explicit `.id` keeps this throttled separately
      # from the "failed to apply" diagnostic below.
      # nolint next: object_usage_linter. Read by the "{msg}" template below.
      msg <- sprintf(
        "Filter '%s' could not be read: %s",
        id, conditionMessage(spec)
      )
      dev_inform("{msg}", .id = "phs_filter_read_error")
      next
    }

    # NULL spec means "this filter is not restricting rows" - the
    # universal opt-out from build_filter_spec(). Not an event.
    if (is.null(spec)) next

    missing <- filter_missing_columns(df, spec)
    if (length(missing) > 0L) {
      outcomes <- c(outcomes, list(record(
        id, spec, "skipped",
        sprintf('column "%s" absent from this dataset', missing[[1L]])
      )))
      next
    }

    result <- tryCatch(apply_single_filter(df, spec), error = function(e) e)

    # Same fail-open treatment as the read site above. A phs_filter_custom()
    # `filter_func` that calls req()/validate() to say "nothing to apply
    # yet" is normal control flow, not a bug.
    if (inherits(result, "shiny.silent.error")) next

    if (inherits(result, "error")) {
      outcomes <- c(outcomes, list(record(
        id, spec, "failed", conditionMessage(result)
      )))
      # Same cli-value precaution as above, and for the same reason - see
      # dev_inform().
      msg <- sprintf(
        "Filter '%s' failed and was not applied: %s",
        id, conditionMessage(result)
      )
      dev_inform("{msg}", .id = "phs_filter_apply_error")
    } else {
      df <- result
      outcomes <- c(outcomes, list(record(id, spec, "applied")))
    }
  }

  list(data = df, outcomes = outcomes)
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
#'   uses global filter scope. Default: \code{NULL}.
#'
#' @return \code{list(data = <data.frame>, outcomes = <list>)}. See
#'   \code{\link{apply_filter_set}()} for the outcome shape.
#'
#' @keywords internal
apply_page_filters <- function(df, session, filters = NULL, page_id = NULL) {
  empty <- list(data = df, outcomes = list())

  # A NULL / non-data-frame `df` has no columns to classify against, so
  # every filter would be misclassified as "skipped" - return empty
  # outcomes rather than fabricate a disclosure. A zero-row data frame is
  # different. Its columns are still present, so filters still classify
  # (and apply) accurately. Do not early-return on nrow(df) == 0L - a
  # component whose data has been filtered down to zero rows is exactly
  # the case where the "Filtered by" disclosure matters most, and an
  # early return here would silently drop it.
  if (is.null(df) || !is.data.frame(df)) {
    return(empty)
  }

  # Source-of-truth scope walk: global + page, deduplicated by id so a
  # page-scoped filter shadows a like-named global filter rather than
  # both being applied. When `filters` is NULL all visible ids
  # participate, otherwise the intersection with the requested set is
  # taken.
  key_map <- find_filter_keys(session,
    scopes  = c("global", "page"),
    page_id = page_id
  )
  if (length(key_map) == 0L) {
    return(empty)
  }

  if (!is.null(filters)) {
    key_map <- key_map[names(key_map) %in% filters]
    if (length(key_map) == 0L) {
      return(empty)
    }
  }

  apply_filter_set(df, session, key_map)
}


#' Columns a filter spec needs but the data does not have
#'
#' @description
#' Single source of truth for "can this filter be applied to this data
#' frame?". Returns the required columns that are absent, so a caller can
#' classify the filter as \code{skipped} before attempting it rather than
#' discovering the problem by catching an error.
#'
#' An absent column is a deliberate no-op, not a failure: filters match
#' across datasets by column name, and a dataset that lacks the column is
#' simply not narrowed by that filter. See
#' \code{vignette("filters-and-interactivity", package = "phsshiny")}.
#'
#' @param df Data frame the filter would be applied to.
#' @param filter_spec List as produced by \code{\link{build_filter_spec}()}.
#'
#' @return Character vector of absent column names, or \code{character(0)}
#'   when nothing is missing or the spec imposes no column requirement.
#'   A spec with no column for a column-based operator is malformed rather
#'   than skippable, so it returns \code{character(0)} and surfaces as a
#'   failure when applied.
#'
#' @keywords internal
filter_missing_columns <- function(df, filter_spec) {
  operator <- filter_spec$operator %||% "=="

  # A custom filter owns its own predicate and declares no columns.
  if (identical(operator, "custom")) {
    return(character(0))
  }

  cols <- if (identical(operator, "scoped")) {
    if (!is.null(filter_spec$column$by_level)) {
      # Records mode: only the column for the level the user picked is
      # checked. If the level is not in the mapping (defensive against
      # malformed specs), no column is required.
      if (filter_spec$value$level %in% names(filter_spec$column$by_level)) {
        unname(filter_spec$column$by_level[[filter_spec$value$level]])
      } else {
        NULL
      }
    } else {
      # Lookup mode: both the level column and the value column are read.
      c(filter_spec$column$level, filter_spec$column$value)
    }
  } else {
    filter_spec$column
  }

  if (is.null(cols) || length(cols) == 0L) {
    return(character(0))
  }
  setdiff(as.character(cols), names(df))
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
  switch(operator,

    # Equality (single value)
    "==" = {
      mask <- !is.na(df[[column]]) & df[[column]] == value
      df[mask, , drop = FALSE]
    },

    # Membership (multiple values)
    "%in%" = {
      if (length(value) == 0) {
        return(df[FALSE, , drop = FALSE]) # No values selected = empty result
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
            paste0(
              "phs_filter_select_scoped: data must contain column ",
              "`%s` to apply this filter at level `%s`"
            ),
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
            paste0(
              "phs_filter_select_scoped: data must contain both `%s` ",
              "and `%s` columns to apply this filter"
            ),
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
#' @details
#' Filters are found through the registry every materialiser writes to, so
#' a page whose id is \code{"global"} keeps its own scope.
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
  scopes <- if (is.null(page_id)) "global" else c("global", "page")
  keys <- find_filter_keys(session, scopes = scopes, page_id = page_id)

  filters <- list()
  for (key in keys) {
    filter_reactive <- session$userData[[key]]
    if (!is.function(filter_reactive)) next
    filter_spec <- tryCatch(filter_reactive(), error = function(e) NULL)
    if (!is.null(filter_spec)) filters[[filter_spec$id]] <- filter_spec$value
  }
  filters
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
#' @return \code{list(data = <data.frame>, outcomes = <list>)}. See
#'   \code{\link{apply_filter_set}()} for the outcome shape.
#'
#' @keywords internal
apply_component_filters <- function(df, session, component_id) {
  empty <- list(data = df, outcomes = list())

  # See the matching comment in apply_page_filters(). NULL / non-data-frame
  # is the only case where outcomes are genuinely unknowable. A zero-row
  # `df` is common here specifically because apply_page_filters() may have
  # already narrowed it to zero rows - that must not stop this component's
  # own filters from being classified and disclosed.
  if (is.null(df) || !is.data.frame(df)) {
    return(empty)
  }

  key_map <- find_filter_keys(session,
    scopes       = "component",
    component_id = component_id
  )
  if (length(key_map) == 0L) {
    return(empty)
  }

  apply_filter_set(df, session, key_map)
}


#' Create a filtered data + outcomes reactive
#'
#' @description
#' The single computation behind both the data a component renders and the
#' disclosure it shows. Returning them together guarantees they cannot
#' disagree, because the caption reports what the apply step actually did
#' rather than re-deriving its own answer from a second pass over the data.
#'
#' Within a session, one bundle is built per data object, page and
#' component scope, and handed to every component that asks for the same
#' one. Two components showing one dataset on one page therefore run the
#' filter pass once between them rather than once each.
#'
#' @param data Data frame, a zero-argument function returning one, or a
#'   \code{\link{phs_data}()} declaration.
#' @param filters \code{"all"}, a character vector of filter ids, or
#'   \code{NULL} to opt out of page filters entirely.
#' @param context List. May carry \code{page_id} and \code{component_id},
#'   both resolved once by the caller before this function runs (see
#'   \code{\link{build_data_component_server}()} for why the same page id
#'   must hold for every reactive fire). A \code{NULL} \code{page_id} does
#'   not mean "use whichever page is current" - it makes
#'   \code{\link{find_filter_keys}()} skip page scope entirely, so only
#'   global-scoped filters are matched.
#'
#' @return A function that, given \code{session}, returns a reactive
#'   yielding \code{list(data = <data.frame>, outcomes = <list>)}.
#'
#' @keywords internal
make_filtered_bundle <- function(data, filters, context) {
  function(session) {
    store <- session_data_store(session)
    key <- bundle_cache_key(data, filters, context)
    existing <- store[[key]]
    if (!is.null(existing)) {
      return(existing)
    }

    bundle <- shiny::reactive({
      df <- resolve_component_data(data)
      outcomes <- list()

      if (!is.null(filters)) {
        filter_ids <- if (identical(filters, "all")) NULL else filters
        # context$page_id was already resolved by the caller and must not
        # be re-read from session$userData here - see
        # build_data_component_server() for why.
        res <- apply_page_filters(df, session,
          filters = filter_ids,
          page_id = context$page_id
        )
        df <- res$data
        outcomes <- c(outcomes, res$outcomes)
      }

      if (!is.null(context$component_id)) {
        res <- apply_component_filters(df, session, context$component_id)
        df <- res$data
        outcomes <- c(outcomes, res$outcomes)
      }

      list(data = df, outcomes = outcomes)
    })

    store[[key]] <- bundle
    bundle
  }
}


# One frame from whatever a component holds. A declaration goes through
# the process store, so its origin is read once per worker.
resolve_component_data <- function(data) {
  if (is_phs_data(data)) {
    return(read_declared_data(data))
  }
  if (is.function(data)) {
    return(data())
  }
  data
}


# The identity a session shares bundles by. A declaration shares by id, a
# plain frame or function by the object itself, so two components handed
# the same frame share without the author declaring anything. The address
# stays a safe identity because the reactive stored under it holds the
# object, so nothing else can take that address while the entry lives.
component_data_identity <- function(data) {
  if (is_phs_data(data)) {
    return(paste0("phs_data:", data$id))
  }
  paste0("object:", rlang::obj_address(data))
}


# Page and component scope join the data identity, because the same data
# filtered on two pages is two different answers, and a component with its
# own control panel narrows further than its neighbours do. The filters a
# component names join it too, since two components can hold one frame and
# subscribe to different filters.
bundle_cache_key <- function(data, filters, context) {
  paste(
    component_data_identity(data),
    context$page_id %||% "",
    context$component_id %||% "",
    rlang::hash(filters),
    sep = "|"
  )
}


#' The per-session bundle store
#'
#' @description
#' An environment held on \code{session$userData}, created on first use.
#' It holds the filtered bundles a session has already built, so a second
#' component showing the same data gets the reactive the first one built
#' rather than one of its own.
#'
#' @param session The Shiny session.
#' @return An environment.
#' @keywords internal
session_data_store <- function(session) {
  store <- session$userData[[".phs_data_bundles"]]
  if (is.null(store)) {
    store <- new.env(parent = emptyenv())
    session$userData[[".phs_data_bundles"]] <- store
  }
  store
}


#' Create a filtered data reactive
#'
#' @description
#' Data-only view over \code{\link{make_filtered_bundle}()}. This is the
#' shape \code{\link{phs_get_data}()} returns to app authors, so it yields
#' a data frame and nothing else.
#'
#' @inheritParams make_filtered_bundle
#'
#' @return A function that, given \code{session}, returns a reactive
#'   yielding the filtered data frame.
#'
#' @keywords internal
make_filtered_reactive <- function(data, filters, context) {
  function(session) {
    bundle <- make_filtered_bundle(data, filters, context)(session)
    shiny::reactive(bundle()$data)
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
#' @param data Data frame, a function returning a data frame, or a
#'   \code{\link{phs_data}()} declaration. The base dataset to filter. A
#'   function is the reactive-style shape (e.g. \code{function() { ... }}).
#'   Components handed the same declaration, or the same data frame, share
#'   one read of it, and on one page they share one filtered bundle.
#' @param session Shiny session object (the \code{session} argument inside your
#'   \code{phs_custom()} server function).
#' @param filters \code{"all"} (default) to apply all active page filters,
#'   \code{NULL} to return data unfiltered, or a character vector of specific
#'   filter IDs to apply.
#' @param page_id Character or \code{NULL}. Which page's filters to read.
#'   Leave as \code{NULL} (the default) and the current page is detected
#'   automatically, the moment this function is called. Set it explicitly
#'   only if you want to read another page's filters instead of the one
#'   this code is running on.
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
#'       plotly::plot_ly(data_r(),
#'         x = ~Date, y = ~Count,
#'         type = "scatter", mode = "lines"
#'       )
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
  # Resolved now, at call time, not inside the reactive, so a later
  # re-fire cannot pick up another page's id after a different component
  # has since initialised. See build_data_component_server() for the full
  # explanation.
  if (is.null(page_id)) {
    page_id <- session$userData[["phs_page_id"]]
  }
  make_filtered_reactive(data, filters, list(page_id = page_id))(session)
}


#' Read a switch control value
#'
#' @description
#' Reads the current value of a \code{\link{phs_switch}()} control from
#' within a reactive context, such as inside \code{render_func} of
#' \code{\link{phs_chart}()} or inside a \code{\link{phs_custom}()} server
#' function. The switch must have been declared in the same page's
#' \code{\link{phs_control_panel}()}. Inside a chart, table or KPI with its own
#' control panel, that component's switch is read first, then the page's, then
#' the app's.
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
#'     col <- if (metric == "counts") "Admissions" else "Rate"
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
      call. = FALSE
    )
    return(default)
  }
  if (is.null(page_id)) {
    page_id <- session$userData[["phs_page_id"]] %||% "global"
  }
  component_id <- session$userData[["phs_component_id"]]
  keys <- c(
    if (!is.null(component_id)) paste0(component_id, "_switch_", id),
    paste0(page_id, "_switch_", id),
    paste0("global_switch_", id)
  )
  rfn <- NULL
  for (key in keys) {
    rfn <- session$userData[[key]]
    if (is.function(rfn)) break
  }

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
#'     phs_require_data(data) # exit cleanly if filtered to zero rows
#'     ggplot2::ggplot(data, ggplot2::aes(x, y)) +
#'       ggplot2::geom_line()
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


# ---------------------------------------------------------------------------
# Shared caption vocabulary
# ---------------------------------------------------------------------------
# Every caption - the block under a table or chart, the bounded slot on a
# KPI card - names a filter and states its value through the helpers
# below, so the same filter can never be worded two ways depending on
# which component is disclosing it.

#' Index filter descriptors by id
#'
#' @description
#' Collects the descriptors that can explain a filter id, in the order
#' their scopes are resolved.
#' \describe{
#'   \item{Global}{Read from \code{session$userData$global_filter_descriptors},
#'     set once by \code{build_app_core}. Visible to every page.}
#'   \item{Page}{Passed in through \code{filter_descriptors}.
#'     \code{session$userData} is deliberately not a lookup source for these
#'     because it is shared across all page module sessions, so another
#'     page's panel server may have overwritten it before this runs.}
#'   \item{Component}{Passed in through \code{component_filter_descriptors},
#'     so a component-scoped filter is named rather than shown as a bare id.}
#' }
#'
#' @param session Shiny session object.
#' @param filter_descriptors List of page-level filter descriptor objects.
#' @param component_filter_descriptors List or \code{NULL}. Descriptor
#'   objects for a component-scoped panel.
#'
#' @return A named list of descriptors, keyed by filter id. Empty when
#'   nothing is declared.
#'
#' @keywords internal
build_filter_descriptor_map <- function(session,
                                        filter_descriptors,
                                        component_filter_descriptors = NULL) {
  all_descs <- c(
    session$userData$global_filter_descriptors %||% list(),
    filter_descriptors %||% list(),
    component_filter_descriptors %||% list()
  )
  if (length(all_descs) == 0L) {
    return(list())
  }
  stats::setNames(all_descs, vapply(all_descs, `[[`, character(1), "id"))
}

#' Write a filter spec's value as caption text
#'
#' @description
#' Turns the value a filter was applied with into the text a caption
#' shows. Exhaustive, with no truncation. Range and date values are joined
#' with an en-dash, and a list of values is sorted alphabetically so the
#' same selection always reads the same way.
#'
#' @param spec The filter spec recorded against an outcome, or \code{NULL}
#'   when the filter was not restricting rows.
#' @param desc The descriptor that declared the filter, or \code{NULL}.
#'   Read only for a scoped filter's "all levels" wording.
#'
#' @return A single string, or \code{NULL} when there is no spec.
#'
#' @keywords internal
filter_spec_value_text <- function(spec, desc = NULL) {
  if (is.null(spec)) {
    return(NULL)
  }

  # A scoped filter carries a two-part value (a level plus the items
  # picked within it) and needs its own wording. The generic paths below
  # would otherwise produce length-2 logicals and unreadable coercion
  # output.
  if (identical(spec$operator, "scoped")) {
    # In records mode the level label is the level entry (the names of
    # the descriptor's `levels` map), in lookup mode it is the value
    # found in the level_column. Either way it is already the
    # user-facing string.
    lvl_label <- spec$value$level
    value_text <- if (is.null(spec$value$value) ||
      length(spec$value$value) == 0L) {
      if (!is.null(desc) && nzchar(desc$all_label %||% "")) {
        desc$all_label
      } else {
        "All"
      }
    } else {
      paste(sort(as.character(spec$value$value)), collapse = ", ")
    }
    return(sprintf("%s (%s)", value_text, lvl_label))
  }

  val <- spec$value
  if (length(val) == 2 && (inherits(val, "Date") ||
    (is.numeric(val) && !identical(spec$operator, "%in%")))) {
    return(paste(val, collapse = " \u2013 "))
  }
  paste(sort(as.character(val)), collapse = ", ")
}

#' Name an outcome's filter and state its value
#'
#' @description
#' The single lookup behind every caption. Falls back to the bare filter
#' id when no descriptor declares a label.
#'
#' @param outcome One entry of the outcome record, as
#'   \code{\link{apply_filter_set}()} builds it.
#' @param desc_map Named list of descriptors from
#'   \code{\link{build_filter_descriptor_map}()}.
#'
#' @return \code{list(label, value_text)}. \code{value_text} is
#'   \code{NULL} when the outcome carries no spec.
#'
#' @keywords internal
filter_outcome_parts <- function(outcome, desc_map) {
  filter_id <- outcome$id
  # A NULL or zero-length id should never happen in practice (every
  # producer in apply_filter_set() sets a real id), but asking a list for
  # a name it does not have with `[[` raises an error rather than quietly
  # returning nothing - guard it explicitly so a malformed outcome
  # degrades to an unlabelled entry instead of crashing the caption.
  desc <- if (!is.null(filter_id) && length(filter_id) == 1L) {
    desc_map[[filter_id]]
  } else {
    NULL
  }
  list(
    label      = if (!is.null(desc)) desc$label else filter_id,
    value_text = filter_spec_value_text(outcome$spec, desc)
  )
}

#' Write the disclosure for a filter that did not narrow the data
#'
#' @description
#' Covers both non-applied outcomes. A \code{skipped} filter states the
#' reason recorded for it, a \code{failed} one says it could not be
#' applied. Shared so a table and a KPI reading the same outcome say the
#' same thing.
#'
#' @param outcome One entry of the outcome record.
#' @param label The filter's human label, from
#'   \code{\link{filter_outcome_parts}()}.
#'
#' @return A single string.
#'
#' @keywords internal
filter_not_applied_text <- function(outcome, label) {
  if (identical(outcome$outcome, "failed")) {
    return(sprintf("%s could not be applied", label))
  }
  # apply_filter_set() always sets a reason for a "skipped" outcome, and
  # the fallback guards the shape rather than the value. sprintf()
  # silently returns character(0), dropping the whole disclosure, if
  # `reason` is ever NULL - a silent-failure shape not worth leaving
  # latent on a governance path.
  sprintf(
    "%s not applied \u2014 %s", label,
    outcome$reason %||% "not applied to this dataset"
  )
}


#' Labels for each filter scope in a caption
#'
#' @param content_page_count Integer. Content pages in the app. With one
#'   page, "All pages" would mislead, so global filters read as "This page".
#' @param component_noun Character. "chart", "table" or "card".
#'
#' @return Named character vector with \code{global}, \code{page},
#'   \code{section} and \code{component}.
#' @keywords internal
caption_scope_labels <- function(content_page_count = 2L, component_noun = "card") {
  c(
    global    = if (identical(as.integer(content_page_count), 1L)) "This page" else "All pages",
    page      = "This page",
    section   = "This section",
    component = paste("This", component_noun)
  )
}


#' Group filter outcomes by scope
#'
#' @description
#' Scopes are listed in the order filters apply, global first. Scopes that
#' share a label (global and page on a one-page app) become one group.
#'
#' @param outcomes Outcome list from \code{\link{apply_filter_set}()}.
#' @param desc_map Named descriptor list from
#'   \code{\link{build_filter_descriptor_map}()}.
#' @param scope_labels Named vector from \code{caption_scope_labels()}.
#'
#' @return A list of \code{list(label, active, not_applied, not_applied_kind)}.
#'   \code{not_applied_kind} holds \code{"skipped"} or \code{"failed"} for
#'   each entry of \code{not_applied}, at the same index. Groups with
#'   nothing to say are dropped.
#' @keywords internal
caption_scope_groups <- function(outcomes, desc_map, scope_labels) {
  # An outcome whose scope is unknown (a registry entry missing its
  # scope) still narrowed the data, and must still be disclosed. It
  # joins the component group, the most local one, rather than being
  # silently dropped.
  outcomes <- lapply(outcomes, function(o) {
    if (is.null(o$scope) || is.na(o$scope)) o$scope <- "component"
    o
  })

  scope_order <- c("global", "page", "section", "component")
  groups <- list()
  for (scope in scope_order) {
    label <- scope_labels[[scope]]
    in_scope <- Filter(function(o) identical(o$scope, scope), outcomes)
    active <- character(0)
    not_applied <- character(0)
    # not_applied_kind carries "skipped" or "failed" alongside the text at
    # the same index, so a renderer can style a failed filter differently
    # from an intentional skip without re-deriving which is which.
    not_applied_kind <- character(0)
    for (o in in_scope) {
      parts <- filter_outcome_parts(o, desc_map)
      if (identical(o$outcome, "applied")) {
        if (!is.null(parts$value_text)) {
          active <- c(active, paste0(parts$label, " = ", parts$value_text))
        }
      } else {
        not_applied <- c(not_applied, filter_not_applied_text(o, parts$label))
        not_applied_kind <- c(not_applied_kind, o$outcome)
      }
    }
    if (length(active) == 0L && length(not_applied) == 0L) next
    existing <- which(vapply(groups, `[[`, "", "label") == label)
    if (length(existing) == 1L) {
      groups[[existing]]$active <- c(groups[[existing]]$active, active)
      groups[[existing]]$not_applied <- c(groups[[existing]]$not_applied, not_applied)
      groups[[existing]]$not_applied_kind <- c(
        groups[[existing]]$not_applied_kind, not_applied_kind
      )
    } else {
      groups[[length(groups) + 1L]] <- list(
        label = label, active = active, not_applied = not_applied,
        not_applied_kind = not_applied_kind
      )
    }
  }
  groups
}


#' One sentence per scope, for accessible names and tooltips
#' @param groups List from \code{caption_scope_groups()}.
#' @return A single string.
#' @keywords internal
caption_scope_text <- function(groups) {
  sentences <- vapply(groups, function(g) {
    paste0(g$label, ": ", paste(c(g$active, g$not_applied), collapse = ", "), ".")
  }, character(1))
  paste(sentences, collapse = " ")
}


#' Build Filter Caption for Components
#'
#' @description
#' Builds the "Filtered by" caption shown under a table or chart, grouped
#' by scope (all pages, this page, this component) in the order filters
#' apply. The caption never works out its own answer. It reads the same
#' \code{applied} / \code{skipped} / \code{failed} outcome that
#' \code{\link{apply_filter_set}()} already recorded for each filter, so
#' what it discloses can never drift from what actually happened to the
#' data. A \code{skipped} filter (its column is absent from this
#' component's data) is still shown as "not applied", because active
#' filters must always be disclosed even when they had no effect on this
#' dataset. A \code{failed} filter reads the same way, through the same
#' wording.
#'
#' @param session Shiny session object.
#' @param filter_descriptors List of page-level filter descriptor objects,
#'   used to look up each filter's label.
#' @param outcomes_r Reactive returning the per-filter outcome record from
#'   \code{\link{make_filtered_bundle}()}, or \code{NULL} when the
#'   component holds no data.
#' @param component_filter_descriptors List or \code{NULL}. Descriptor
#'   objects for the component-scoped panel, used to label
#'   component-scoped filter ids.
#' @param scope_labels Named vector from \code{caption_scope_labels()},
#'   naming each scope group.
#'
#' @return A reactive that returns an HTML tag, or \code{NULL} if no
#'   caption is needed.
#'
#' @keywords internal
build_component_filter_caption <- function(session,
                                           filter_descriptors,
                                           outcomes_r = NULL,
                                           component_filter_descriptors = NULL,
                                           scope_labels = caption_scope_labels()) {
  shiny::reactive({
    desc_map <- build_filter_descriptor_map(
      session, filter_descriptors, component_filter_descriptors
    )
    outcomes <- if (is.null(outcomes_r)) list() else outcomes_r()
    groups <- caption_scope_groups(outcomes, desc_map, scope_labels)
    if (length(groups) == 0L) {
      return(NULL)
    }

    group_tags <- lapply(groups, function(g) {
      htmltools::tags$span(
        class = "phs-filter-caption-group",
        htmltools::tags$span(class = "phs-filter-caption-scope", paste0(g$label, ":")),
        if (length(g$active) > 0L) {
          htmltools::tags$span(
            class = "phs-filter-caption-active",
            paste0(" ", paste(g$active, collapse = ", "), ".")
          )
        },
        lapply(seq_along(g$not_applied), function(i) {
          msg <- g$not_applied[[i]]
          failed <- identical(g$not_applied_kind[[i]], "failed")
          htmltools::tags$span(
            class = if (failed) "phs-filter-caption-failed" else "phs-filter-caption-skipped",
            bsicons::bs_icon(
              if (failed) "exclamation-triangle-fill" else "exclamation-triangle"
            ),
            paste0(" ", msg, ".")
          )
        })
      )
    })

    htmltools::tags$div(
      class = "phs-component-filter-caption",
      `aria-label` = paste("Filtered by.", caption_scope_text(groups)),
      `aria-live` = "polite",
      htmltools::tags$span(
        class = "phs-filter-caption-lead",
        bsicons::bs_icon("funnel"), " Filtered by"
      ),
      group_tags
    )
  })
}


#' Build the bounded filter caption for a KPI card
#'
#' @description
#' The KPI equivalent of \code{\link{build_component_filter_caption}()},
#' reading the same outcome record through the same label lookup. A card
#' is small and a headline figure is the component most able to mislead,
#' so the slot is bounded by construction rather than by trimming.
#' \describe{
#'   \item{Two or fewer applied filters}{Their labels and values are
#'     shown, which is the common case and the most useful.}
#'   \item{More than two}{Labels only, so the line cannot grow without
#'     limit. The values stay reachable through the slot's accessible
#'     name and its tooltip.}
#'   \item{A filter that did not narrow this card's data}{Shown in full,
#'     never abbreviated, because that is the case where a reader would
#'     otherwise be misled about what the number covers.}
#' }
#' Substitutable with \code{\link{build_component_filter_caption}()} at
#' the one call site that builds a caption, so
#' \code{\link{build_data_component_server}()} needs no per-component
#' branch.
#'
#' @inheritParams build_component_filter_caption
#'
#' @return A reactive that returns an HTML tag, or \code{NULL} if no
#'   caption is needed.
#'
#' @keywords internal
build_kpi_filter_caption <- function(session,
                                     filter_descriptors,
                                     outcomes_r = NULL,
                                     component_filter_descriptors = NULL,
                                     scope_labels = caption_scope_labels()) {
  shiny::reactive({
    desc_map <- build_filter_descriptor_map(
      session, filter_descriptors, component_filter_descriptors
    )

    # A KPI shows a caption whenever there is an outcome to disclose,
    # whatever its own `filters` argument says. That is the same rule
    # build_component_filter_caption() uses. With no outcomes there is
    # nothing to report, so the slot stays empty.
    outcomes <- if (is.null(outcomes_r)) list() else outcomes_r()
    if (length(outcomes) == 0L) {
      return(NULL)
    }

    applied_labels <- character(0)
    applied_details <- character(0)
    not_applied <- character(0)

    for (outcome in outcomes) {
      parts <- filter_outcome_parts(outcome, desc_map)
      label <- parts$label

      if (identical(outcome$outcome, "skipped") ||
        identical(outcome$outcome, "failed")) {
        not_applied <- c(not_applied, filter_not_applied_text(outcome, label))
        next
      }
      # No value text means the filter was not restricting rows, so there
      # is nothing to disclose for it.
      if (is.null(parts$value_text)) next

      applied_labels <- c(applied_labels, label)
      applied_details <- c(
        applied_details,
        paste0(label, ": ", parts$value_text)
      )
    }

    if (length(applied_details) == 0L && length(not_applied) == 0L) {
      return(NULL)
    }

    # A value can itself contain a comma, so label and value pairs are
    # separated with a vertical bar. A list of bare labels cannot, so
    # commas read better there.
    visible_applied <- if (length(applied_details) <= 2L) {
      paste(applied_details, collapse = " | ")
    } else {
      paste(applied_labels, collapse = ", ")
    }

    compose <- function(applied_text) {
      paste(
        c(
          if (length(applied_details) > 0L) {
            paste0("Filtered by: ", applied_text)
          },
          not_applied
        ),
        collapse = "; "
      )
    }
    # The visible slot stays the bounded short form above. The accessible
    # name and tooltip carry the full grouped-by-scope text instead, so a
    # screen reader or a hover always gets which control to change, not
    # just an abbreviated list of labels.
    full_text <- paste(
      "Filtered by.",
      caption_scope_text(caption_scope_groups(outcomes, desc_map, scope_labels))
    )

    htmltools::tags$span(
      class = "phs-kpi-caption-text",
      # A span carries no role of its own and a screen reader may then
      # ignore a name set on it, so the caption is marked as a note and
      # the full detail reaches assistive technology through the name.
      role = "note",
      title = full_text,
      `aria-label` = full_text,
      compose(visible_applied)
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
    if (page_has_filtered_components(child)) {
      return(TRUE)
    }
  }
  FALSE
}
