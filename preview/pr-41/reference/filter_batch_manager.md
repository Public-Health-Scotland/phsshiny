# Filter Batch-Mode Lifecycle Manager

Encapsulates everything that's specific to batch-mode filter behaviour
(`phs_control_panel(mode = "batch")`). In batch mode the user can adjust
filter inputs without those changes immediately propagating to data
components - changes are staged in a server-side reactive store and only
commit on click of the "Apply filters" button. While there are
un-committed changes, a Shiny custom message tells the client-side JS to
reveal the Apply button.

Concretely, the batch manager owns:

1.  `staged_rv`: the reactive store of committed filter specs. Replaces
    the descriptor's input as the source of truth read by downstream
    consumers (`phs_table`, `phs_chart`, `phs_kpi`).

2.  `session$userData` overrides for both page-scoped and global-scoped
    filter keys. Each key reads from `staged_rv` instead of `input`
    directly. Optional page filters that haven't been added yet always
    read `NULL` so they don't contribute to the active filter set.

3.  Apply observer: commits every filter input value to `staged_rv` (and
    propagates global-filter commits to
    `session$userData$global_filter_rv`, the cross-page source of truth
    used in instant mode).

4.  Unsaved-indicator observer: re-evaluates whether any current input
    value differs from its staged spec; sends a custom Shiny message
    (`phs_filter_apply`) so the JS handler in `phs-control-panel.js` can
    show or hide the Apply button.

5.  Updates `last_applied_rv` on each Apply, so reset handlers can reach
    back to the most recently committed value.

Instant-mode behaviour stays in `materialise.phs_control_panel` - this
manager is invoked only when `batch_mode` is `TRUE`.

## Usage

``` r
filter_batch_manager(
  input,
  session,
  ns,
  page_filter_items,
  global_filter_items,
  added_rv,
  last_applied_rv,
  filter_prefix,
  group_ids = list()
)
```

## Arguments

- input, session:

  The Shiny reactive context.

- ns:

  Namespace function (used to compose the Apply button id).

- page_filter_items:

  List of `phs_filter` descriptors scoped to this page (or component,
  when the panel is inline).

- global_filter_items:

  List of `phs_filter` descriptors scoped to the whole app (read-write
  across pages).

- added_rv:

  `reactiveValues` owned by the panel server, tracking which optional
  filters have been "Added" via the Edit-filters menu. Required input
  because optional gating must short-circuit the staged read.

- last_applied_rv:

  `reactiveValues` owned by the panel server, storing the most recent
  applied raw input value for each filter. Updated on each Apply so
  reset handlers can find the post-Apply value.

- filter_prefix:

  Character. The page-scoped prefix for `session$userData` keys (e.g.
  `"home_filter_"`). Computed by the panel from `context$component_id`
  or `context$page_id`.

- group_ids:

  Named list mapping each sidebar group key to its filter ids, so the
  unsaved marker can show on the group that holds the change.

## Value

The `staged_rv` `reactiveValues` so the panel server can read it inside
reset / clear handlers.
