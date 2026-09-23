#' Filter Batch-Mode Lifecycle Manager
#'
#' @description
#' Encapsulates everything that's specific to batch-mode filter behaviour
#' (\code{phs_control_panel(mode = "batch")}). In batch mode the user can
#' adjust filter inputs without those changes immediately propagating to
#' data components - changes are staged in a server-side reactive store
#' and only commit on click of the "Apply filters" button. While there are
#' un-committed changes, a Shiny custom message tells the client-side JS
#' to reveal the Apply button.
#'
#' Concretely, the batch manager owns:
#' \enumerate{
#'   \item \code{staged_rv}: the reactive store of committed filter specs.
#'         Replaces the descriptor's input as the source of truth read by
#'         downstream consumers (\code{phs_table}, \code{phs_chart}, \code{phs_kpi}).
#'   \item \code{session$userData} overrides for both page-scoped and
#'         global-scoped filter keys. Each key reads from \code{staged_rv}
#'         instead of \code{input} directly. Optional page filters that
#'         haven't been added yet always read \code{NULL} so they don't
#'         contribute to the active filter set.
#'   \item Apply observer: commits every filter input value to
#'         \code{staged_rv} (and propagates global-filter commits to
#'         \code{session$userData$global_filter_rv}, the cross-page source
#'         of truth used in instant mode).
#'   \item Unsaved-indicator observer: re-evaluates whether any current
#'         input value differs from its staged spec; sends a custom Shiny
#'         message (\code{phs_filter_apply}) so the JS handler in
#'         \code{phs-control-panel.js} can show or hide the Apply button.
#'   \item Updates \code{last_applied_rv} on each Apply, so reset
#'         handlers can reach back to the most recently committed value.
#' }
#'
#' Instant-mode behaviour stays in \code{materialise.phs_control_panel} -
#' this manager is invoked only when \code{batch_mode} is \code{TRUE}.
#'
#' @param input,session The Shiny reactive context.
#' @param ns Namespace function (used to compose the Apply button id).
#' @param page_filter_items List of \code{phs_filter} descriptors scoped
#'   to this page (or component, when the panel is inline).
#' @param global_filter_items List of \code{phs_filter} descriptors scoped
#'   to the whole app (read-write across pages).
#' @param added_rv \code{reactiveValues} owned by the panel server,
#'   tracking which optional filters have been "Added" via the Edit-filters
#'   menu. Required input because optional gating must short-circuit the
#'   staged read.
#' @param last_applied_rv \code{reactiveValues} owned by the panel server,
#'   storing the most recent applied raw input value for each filter.
#'   Updated on each Apply so reset handlers can find the post-Apply value.
#' @param filter_prefix Character. The page-scoped prefix for
#'   \code{session$userData} keys (e.g. \code{"home_filter_"}). Computed
#'   by the panel from \code{context$component_id} or \code{context$page_id}.
#' @param group_ids Named list mapping each sidebar group key to its filter
#'   ids, so the unsaved marker can show on the group that holds the change.
#'
#' @return The \code{staged_rv} \code{reactiveValues} so the panel server
#'   can read it inside reset / clear handlers.
#' @keywords internal
filter_batch_manager <- function(input, session, ns,
                                 page_filter_items, global_filter_items,
                                 added_rv, last_applied_rv,
                                 filter_prefix, group_ids = list()) {
  staged_rv <- shiny::reactiveValues()
  for (f in c(page_filter_items, global_filter_items)) {
    staged_rv[[f$id]] <- NULL
  }

  # session$userData overrides for page filters: reads route through
  # staged_rv so an unapplied edit doesn't reach data components. Optional
  # filters that haven't been added yet read NULL.
  for (f in page_filter_items) {
    local({
      filter <- f
      fid <- filter$id
      fkey <- paste0(filter_prefix, fid)
      is_opt <- isTRUE(filter$optional)
      session$userData[[fkey]] <- shiny::reactive({
        if (is_opt && !isTRUE(added_rv[[fid]])) {
          return(NULL)
        }
        staged_rv[[fid]]
      })
    })
  }

  # Same for global filters. The individual filter materialisers register
  # an instant-mode reactive on this key by default; the override here
  # replaces it for the duration of the panel module's lifetime.
  for (f in global_filter_items) {
    local({
      fid <- f$id
      fkey <- paste0("global_filter_", fid)
      session$userData[[fkey]] <- shiny::reactive({
        staged_rv[[fid]]
      })
    })
  }

  # Apply observer: commit current input values into staged_rv (and into
  # the cross-page global_filter_rv for global filters).
  shiny::observeEvent(input[["apply_filters"]],
    {
      for (f in page_filter_items) {
        if (isTRUE(f$optional) && !isTRUE(added_rv[[f$id]])) next
        val <- read_filter_input(input, f)
        # A cleared range/date-range box reaches here as a value with a
        # stray NA on one side. filter_range_val_cleared() catches this so
        # NULL ("no filter") is committed instead of build_filter_spec().
        staged_rv[[f$id]] <- if (filter_range_val_cleared(f, val)) {
          NULL
        } else {
          build_filter_spec(f, val)
        }
        last_applied_rv[[f$id]] <- val
      }

      rv <- session$userData$global_filter_rv
      for (f in global_filter_items) {
        val <- read_filter_input(input, f)
        spec <- if (filter_range_val_cleared(f, val)) {
          NULL
        } else {
          build_filter_spec(f, val)
        }
        staged_rv[[f$id]] <- spec
        last_applied_rv[[f$id]] <- val
        if (!is.null(rv)) rv[[f$id]] <- spec
      }
    },
    ignoreNULL = TRUE
  )

  # Unsaved-indicator: every input change re-evaluates whether the current
  # value differs from the staged spec. Result is broadcast to the JS
  # handler so it can toggle Apply-button visibility.
  apply_btn_id <- ns("apply_filters")
  page_ids <- vapply(page_filter_items, `[[`, character(1), "id")
  shiny::observe({
    all_filter_items <- c(page_filter_items, global_filter_items)
    unsaved <- vapply(all_filter_items, function(f) {
      # Optional page filters that haven't been added contribute no
      # "unsaved-ness" - they're not part of the active set.
      if (isTRUE(f$optional) && f$id %in% page_ids &&
        !isTRUE(added_rv[[f$id]])) {
        return(FALSE)
      }
      current <- tryCatch(
        build_filter_spec(f, read_filter_input(input, f)),
        error = function(e) NULL
      )
      !identical(current, staged_rv[[f$id]])
    }, logical(1))
    names(unsaved) <- vapply(all_filter_items, `[[`, character(1), "id")

    # A component-scoped panel has no sidebar groups at all (group_ids is
    # then empty), and setNames() rejects a NULL/empty name vector, so the
    # group breakdown is only built when there is at least one group.
    groups <- if (length(group_ids) == 0L) {
      list()
    } else {
      lapply(
        stats::setNames(names(group_ids), ns(paste0("group_", names(group_ids)))),
        function(key) any(unsaved[group_ids[[key]]])
      )
    }
    session$sendCustomMessage("phs_filter_apply", list(
      btn_id = apply_btn_id,
      show = any(unsaved),
      groups = groups
    ))
  })

  staged_rv
}
