# ============================================================================
# phs_selection.R -- Selection model helpers
#
# Typed access layer over session$userData for filter / switch / input
# selections. Thin wrappers around the existing reactive-based storage. Slots
# are registered with type, reads go through the registered reactive,
# writes dispatch to the appropriate shiny::update*Input() function when a
# slot is backed by a Shiny input.
#
# Slot types:
#   - flat   : atomic vector of values (or single value) for a column
#   - scoped : list(level, value) for level-first hierarchical selection
#   - range  : two-element vector c(min, max)
#   - custom : opaque R value (paired with descriptor's own filter_func)
#
# Scope: "global" (app-level), "page", or "component"
#
# This module is a Shiny-aware integration the framework can expand.
# Materialiser code calls phs_register_slot() alongside its existing
# session$userData reactive registration, application code reads through
# phs_read_selection().
# ============================================================================

# Internal registry key in session$userData
.SLOT_REGISTRY_KEY <- ".phs_slot_registry"

# Valid slot types
.VALID_SLOT_TYPES <- c("flat", "scoped", "range", "custom")
.VALID_SLOT_SCOPES <- c("global", "page", "component")

# Known input types the update dispatcher can handle. Keep this list in sync
# with .dispatch_input_update() below.
.KNOWN_INPUT_TYPES <- c(
  "select", "selectize", "tree-select",
  "slider", "daterange", "date",
  "checkbox", "text", "numeric"
)


# --- Public API -------------------------------------------------------------

#' Register a selection slot
#'
#' Records metadata about a selection slot - its type, scope, default value,
#' and (optionally) the underlying Shiny input that backs it. Called by
#' filter / switch / input materialisers alongside their existing
#' `session$userData` reactive registration. Adding the registration does
#' not change how the slot's value is computed today, it provides typed
#' metadata that the rest of the framework (and future features such as
#' drill-down or URL state) can rely on.
#'
#' @param id Character. The slot key. By convention this matches the
#'   `session$userData` key used by the slot's backing reactive (e.g.
#'   `"global_filter_board"`, `"page1_filter_board"`,
#'   `"comp_xyz_filter_board"`).
#' @param type Character. One of `"flat"`, `"scoped"`, `"range"`, `"custom"`.
#' @param scope Character. One of `"global"`, `"page"`, `"component"`.
#' @param default The slot's default value, used as the fall-back when the
#'   slot has no registered reactive or it evaluates to `NULL`.
#' @param input_id Optional character. The connected Shiny input ID.
#'   Used by `phs_set_selection()` to call the appropriate `update*Input()`
#'   function.
#' @param input_type Optional character. One of
#'   `r paste0("`", .KNOWN_INPUT_TYPES, "`", collapse = ", ")`.
#'   Selects which update function `phs_set_selection()` dispatches to.
#' @param session A Shiny session. Defaults to the current reactive domain.
#'
#' @return Invisibly returns `id`.
#' @keywords internal
phs_register_slot <- function(id,
                              type,
                              scope,
                              default = NULL,
                              input_id = NULL,
                              input_type = NULL,
                              session = shiny::getDefaultReactiveDomain()) {
  if (is.null(session)) {
    return(invisible(id))
  }
  type <- match.arg(type, .VALID_SLOT_TYPES)
  scope <- match.arg(scope, .VALID_SLOT_SCOPES)
  if (!is.null(input_type)) {
    input_type <- match.arg(input_type, .KNOWN_INPUT_TYPES)
  }
  registry <- session$userData[[.SLOT_REGISTRY_KEY]]
  if (is.null(registry)) registry <- list()
  registry[[id]] <- list(
    id = id,
    type = type,
    scope = scope,
    default = default,
    input_id = input_id,
    input_type = input_type
  )
  session$userData[[.SLOT_REGISTRY_KEY]] <- registry
  invisible(id)
}


#' Read the current value of a selection slot
#'
#' Retrieves the slot's current value by evaluating its registered reactive
#' in `session$userData`. Safe to call from inside other reactives with
#' dependencies tracked.
#'
#' @param id Character. The slot key.
#' @param default A value to return when the slot has no registered reactive
#'   or it evaluates to `NULL`. Falls back to the registered slot's
#'   `default` (from `phs_register_slot()`) when omitted.
#' @param session A Shiny session.
#'
#' @return The slot's current value, or `default` if unavailable.
#' @family selection
#' @keywords internal
#' @export
phs_read_selection <- function(id,
                               default = NULL,
                               session = shiny::getDefaultReactiveDomain()) {
  if (is.null(session)) {
    return(default)
  }
  source <- session$userData[[id]]
  if (is.null(source)) {
    if (!is.null(default)) {
      return(default)
    }
    meta <- .phs_slot_meta(id, session)
    return(if (!is.null(meta)) meta$default else NULL)
  }
  val <- if (is.function(source)) source() else source
  if (is.null(val)) {
    if (!is.null(default)) {
      return(default)
    }
    meta <- .phs_slot_meta(id, session)
    return(if (!is.null(meta)) meta$default else NULL)
  }
  val
}


#' Set the value of a selection slot
#'
#' Writes a new value to the slot. For slots that registered an `input_id`
#' and `input_type`, dispatches to the appropriate `shiny::update*Input()`
#' function so the underlying input (and any UI reading it) updates. For
#' slots without a backing input, currently a no-op with a warning. Planned
#' refactored components will set their `input_id` / `input_type` so
#' programmatic writes work uniformly.
#'
#' Typical use: a future chart-click handler calling
#' `phs_set_selection("global_filter_board", "NHS xxx")` so the board
#' filter UI updates and downstream data components re-render.
#'
#' @param id Character. The slot key.
#' @param value The new value. Validated against the slot's registered type.
#' @param session A Shiny session.
#'
#' @return Invisibly returns `id`.
#' @family selection
#' @keywords internal
#' @export
phs_set_selection <- function(id,
                              value,
                              session = shiny::getDefaultReactiveDomain()) {
  if (is.null(session)) {
    return(invisible(id))
  }
  meta <- .phs_slot_meta(id, session)
  if (is.null(meta)) {
    warning("phs_set_selection: slot '", id, "' is not registered.",
      call. = FALSE
    )
    return(invisible(id))
  }
  .validate_slot_value(meta$type, value)
  if (is.null(meta$input_id) || is.null(meta$input_type)) {
    # Slot has no backing Shiny input -- no-op until the descriptor opts in.
    return(invisible(id))
  }
  .dispatch_input_update(session, meta$input_id, meta$input_type, value)
  invisible(id)
}


#' Subscribe to changes in a selection slot
#'
#' Registers an observer that fires `fn(value)` whenever the slot's value
#' changes. Returns the underlying observer handle so callers can `destroy()`
#' it if needed.
#'
#' @param id Character. The slot key.
#' @param fn A function taking the new value as its single argument.
#' @param session A Shiny session.
#'
#' @return A Shiny observer handle.
#' @family selection
#' @keywords internal
#' @export
phs_on_selection_change <- function(id,
                                    fn,
                                    session = shiny::getDefaultReactiveDomain()) {
  shiny::observe({
    val <- phs_read_selection(id, session = session)
    fn(val)
  })
}


#' List registered slots
#'
#' Returns the slot registry, optionally filtered by scope. Used internally
#' by helpers that need to enumerate active selections (e.g. for building
#' filter descriptions, future URL serialisation, or drill-downs).
#'
#' @param scope Optional. `"global"`, `"page"`, or `"component"` to filter.
#' @param session A Shiny session.
#'
#' @return A named list of slot metadata entries.
#' @keywords internal
phs_list_slots <- function(scope = NULL,
                           session = shiny::getDefaultReactiveDomain()) {
  if (is.null(session)) {
    return(list())
  }
  registry <- session$userData[[.SLOT_REGISTRY_KEY]]
  if (is.null(registry)) {
    return(list())
  }
  if (is.null(scope)) {
    return(registry)
  }
  Filter(function(m) identical(m$scope, scope), registry)
}


# --- Internal helpers -------------------------------------------------------

.phs_slot_meta <- function(id, session) {
  registry <- session$userData[[.SLOT_REGISTRY_KEY]]
  if (is.null(registry)) {
    return(NULL)
  }
  registry[[id]]
}


# Infer a slot's scope from the materialise context, falling back to the
# qualified key's prefix. Callers usually have `context$scope` set, but
# during top-level registrations the prefix is the only signal -
# `global_filter_` -> global; anything else defaults to page.
.infer_slot_scope <- function(key, context = list()) {
  ctx_scope <- context$scope
  if (!is.null(ctx_scope) && ctx_scope %in% .VALID_SLOT_SCOPES) {
    return(ctx_scope)
  }
  if (isTRUE(startsWith(key, "global_filter_")) ||
        isTRUE(startsWith(key, "global_switch_"))) {
    return("global")
  }
  if (!is.null(context$component_id)) {
    return("component")
  }
  "page"
}


.validate_slot_value <- function(type, value) {
  if (is.null(value)) {
    return(invisible(TRUE))
  }
  ok <- switch(type,
    flat   = is.atomic(value),
    scoped = is.list(value) && all(c("level", "value") %in% names(value)),
    range  = is.atomic(value) && length(value) == 2L,
    custom = TRUE
  )
  if (!isTRUE(ok)) {
    stop(sprintf(
      "phs_set_selection: value does not conform to slot type '%s'.",
      type
    ), call. = FALSE)
  }
  invisible(TRUE)
}


.dispatch_input_update <- function(session, input_id, input_type, value) {
  switch(input_type,
    select = shiny::updateSelectInput(session, input_id, selected = value),
    selectize = shiny::updateSelectizeInput(session, input_id, selected = value),
    `tree-select` = session$sendInputMessage(input_id, list(value = value)),
    slider = shiny::updateSliderInput(session, input_id, value = value),
    daterange = shiny::updateDateRangeInput(
      session, input_id,
      start = value[1], end = value[2]
    ),
    date = shiny::updateDateInput(session, input_id, value = value),
    checkbox = shiny::updateCheckboxInput(session, input_id, value = value),
    text = shiny::updateTextInput(session, input_id, value = value),
    numeric = shiny::updateNumericInput(session, input_id, value = value),
    warning(
      "phs_set_selection: unknown input_type '", input_type, "'",
      call. = FALSE
    )
  )
}
