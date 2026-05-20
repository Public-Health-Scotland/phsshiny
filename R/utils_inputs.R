#' Core Input Helpers
#'
#' @description
#' Shared utilities consumed by \code{materialise.phs_input_*()} methods and
#' any downstream system (forms, filters) that layers behaviour on top of a
#' core input.
#'
#' @name utils-inputs
#' @keywords internal
NULL


#' Build the standard accessible wrapper for a core input
#'
#' @description
#' Produces the label + help text + input + error container stack used by
#' every core input. Label is linked to the input via \code{for} / \code{id};
#' help text and error container are wired via \code{aria-describedby}.
#'
#' The inner Shiny input control is rendered by the caller and passed as
#' \code{inner}. The wrapper is deliberately input-type agnostic: any
#' control that accepts an \code{id} and is labelled externally will work.
#'
#' @param descriptor A \code{phs_input_*} descriptor.
#' @param ns Namespace function (typically \code{form_ns}/\code{panel_ns}
#'   producing fully qualified HTML ids).
#' @param inner The rendered input control (an htmltools tag).
#' @param slot_classes Character vector. Additional classes appended to the
#'   outer wrapper. Default: \code{NULL}.
#' @param described_extra Character vector of extra ids to include in
#'   \code{aria-describedby}. Default: \code{NULL}.
#'
#' @return An htmltools \code{<div>} tag.
#' @keywords internal
build_input_wrapper <- function(descriptor, ns, inner,
                                slot_classes = NULL,
                                described_extra = NULL) {
  input_id <- ns(descriptor$id)
  help_id  <- paste0(input_id, "-help")
  error_id <- paste0(input_id, "-error")

  has_help <- !is.null(descriptor$help_text) && nzchar(descriptor$help_text)

  described_by <- c(
    if (has_help) help_id,
    error_id,
    described_extra
  )

  # Detect an unconditional required rule (no `when` clause) so the label
  # can flag the field with a visual + screen-reader-aware asterisk.
  is_required <- FALSE
  if (!is.null(descriptor$rules)) {
    is_required <- any(vapply(descriptor$rules, function(r) {
      identical(r$type, "required") && is.null(r$when)
    }, logical(1)))
  }

  # Client-side rule JSON is attached to the outer field div so
  # phs-form.js can run blur-time validation locally.
  data_rules <- if (!is.null(descriptor$rules)) {
    rules_to_client_json(descriptor$rules)
  } else {
    NULL
  }

  # Both classes are co-applied: `phs-input-field` carries the consolidated
  # SCSS styling (see inst/sass/components/_inputs.scss), `phs-form-field`
  # is kept for phs-form-validation.js which toggles `--error` at runtime
  # and targets character counters / tree-select integration by that class.
  classes <- c("phs-input-field", "phs-form-field", slot_classes)

  wrapper_attrs <- list(
    id = paste0(input_id, "-field"),
    class = paste(classes, collapse = " "),
    `data-field-id` = descriptor$id,
    `data-input-id` = descriptor$id
  )
  if (!is.null(data_rules)) {
    wrapper_attrs[["data-rules"]] <- data_rules
  }

  field <- do.call(htmltools::tags$div, c(wrapper_attrs, list(
    htmltools::tags$label(
      `for` = input_id,
      class = "phs-input-label phs-form-label",
      descriptor$label,
      if (is_required) {
        htmltools::tags$span(
          class = "phs-form-required",
          `aria-hidden` = "true",
          " *"
        )
      }
    ),

    if (has_help) {
      htmltools::tags$div(
        id = help_id,
        class = "phs-input-help phs-form-help",
        descriptor$help_text
      )
    },

    attach_aria_describedby(inner, paste(described_by, collapse = " ")),

    htmltools::tags$div(
      id = error_id,
      class = "phs-input-error phs-form-field-error",
      role = "alert"
    )
  )))

  wrap_conditional_visibility(field, descriptor, ns)
}


#' Wrap an input in a conditional-visibility container
#'
#' @description
#' When \code{descriptor$visible_when} is a function, wraps the input in a
#' div whose \code{display} is toggled by the form module's visibility
#' observer. The container carries \code{data-field-id} so client-side code
#' and server observers can locate it. If \code{visible_when} is
#' \code{NULL}, the input is returned unchanged (no overhead).
#'
#' @param ui The input UI.
#' @param descriptor The input descriptor.
#' @param ns Namespace function.
#' @keywords internal
wrap_conditional_visibility <- function(ui, descriptor, ns) {
  if (is.null(descriptor$visible_when)) return(ui)

  htmltools::tags$div(
    id = paste0(ns(descriptor$id), "-container"),
    class = "phs-form-conditional",
    `data-field-id` = descriptor$id,
    ui
  )
}


#' Attach \code{aria-describedby} to an input tag
#'
#' @description
#' Walks the top-level tag and applies \code{aria-describedby}. If the tag
#' is a wrapper (e.g. Shiny's \code{shiny::dateInput()} returns
#' \code{<div class="shiny-date-input">...}) the attribute is applied to
#' the inner control element. Otherwise it's applied to the tag itself.
#'
#' This is conservative on purpose - we never blindly mutate every
#' descendant. If an input cannot be described via the top-level attribute,
#' the wrapper still links label/help/error via ids, which is sufficient
#' for assistive tech in practice.
#'
#' @param tag An htmltools tag.
#' @param described_by Character. Space-separated list of ids.
#'
#' @return The tag with \code{aria-describedby} set.
#' @keywords internal
attach_aria_describedby <- function(tag, described_by) {
  if (is.null(described_by) || !nzchar(described_by)) return(tag)

  # Tag lists have no attribs slot; apply the attribute to the first child
  # tag (by convention the input control itself, with auxiliary nodes such
  # as a char counter appearing after it).
  if (inherits(tag, "shiny.tag.list") || (is.list(tag) && !inherits(tag, "shiny.tag"))) {
    for (i in seq_along(tag)) {
      if (inherits(tag[[i]], "shiny.tag") || inherits(tag[[i]], "shiny.tag.list")) {
        tag[[i]] <- attach_aria_describedby(tag[[i]], described_by)
        return(tag)
      }
    }
    return(tag)
  }

  if (!inherits(tag, "shiny.tag")) return(tag)

  existing <- tag$attribs[["aria-describedby"]]
  if (!is.null(existing) && nzchar(existing)) {
    described_by <- paste(existing, described_by)
  }
  tag$attribs[["aria-describedby"]] <- described_by
  tag
}


#' Resolve a character vector / named list of choices into (label, value) pairs
#'
#' @description
#' Flattens the "flat" shape of choices (atomic vector or named list of
#' atomics) into parallel \code{labels} / \code{values} character vectors.
#' Tree-shape (nested list) choices are not supported here - the caller
#' should detect tree mode via \code{detect_select_mode()} and pass the
#' nested list directly to \code{build_tree_html()}.
#'
#' @param choices Character vector, named list of atomics, or \code{NULL}.
#' @return A list with \code{labels} and \code{values} character vectors.
#' @keywords internal
resolve_choices <- function(choices) {
  if (is.null(choices) || length(choices) == 0L) {
    return(list(labels = character(0), values = character(0)))
  }

  if (is.list(choices)) {
    values <- vapply(choices, function(x) {
      if (is.list(x)) stop("Nested choices are not supported by resolve_choices; ",
                           "use detect_select_mode() to branch on tree shape",
                           call. = FALSE)
      as.character(x)[[1L]]
    }, character(1))
    labels <- names(choices) %||% values
    labels[!nzchar(labels)] <- values[!nzchar(labels)]
    return(list(labels = unname(labels), values = unname(values)))
  }

  nms <- names(choices)
  if (is.null(nms)) {
    labels <- as.character(choices)
    values <- labels
  } else {
    labels <- ifelse(nzchar(nms), nms, as.character(choices))
    values <- as.character(choices)
  }
  list(labels = unname(labels), values = unname(values))
}


#' Detect the rendering mode of a \code{phs_input_select} choices object
#'
#' @description
#' The unified select primitive supports three rendering modes, selected
#' implicitly from the shape of \code{choices}:
#' \itemize{
#'   \item \strong{flat} - atomic vector (e.g. \code{c("A", "B")}) or named
#'         atomic vector (\code{c(A = "a", B = "b")}). Rendered as a single
#'         flat selectize dropdown.
#'   \item \strong{grouped} - named list whose elements are atomic vectors
#'         (e.g. \code{list(East = c("Fife", "Lothian"),
#'         South = c("Ayrshire", "Borders"))}). Rendered as a selectize dropdown with
#'         \code{<optgroup>} children.
#'   \item \strong{tree} - nested list with at least one list-valued element
#'         (e.g. \code{list(East = c("Fife", "Lothian"))}). Rendered
#'         as the \code{.phs-tree-select} custom component.
#' }
#'
#' \code{NULL} or empty choices resolve to \code{"flat"} (the empty dropdown).
#'
#' @param choices Character vector, list, or \code{NULL}.
#' @return One of \code{"flat"}, \code{"grouped"}, or \code{"tree"}.
#' @keywords internal
detect_select_mode <- function(choices) {
  if (is.null(choices) || length(choices) == 0L) return("flat")
  if (!is.list(choices)) return("flat")
  # `phs_tree_group` is a list with extra class
  has_nested <- any(vapply(choices, function(v) {
    is.list(v) || inherits(v, "phs_tree_group")
  }, logical(1)))
  if (has_nested) return("tree")
  "grouped"
}


#' Count leaf options in a select-choices structure
#'
#' @description
#' Recursively counts atomic (leaf) entries in a flat / grouped / tree
#' choices object. Used by \code{build_tree_select_inner()} to decide
#' whether the in-panel search input is worth showing.
#'
#' @param choices Character vector, named list of atomics, nested list,
#'   or \code{NULL}.
#' @return Integer count of leaves.
#' @keywords internal
count_tree_leaves <- function(choices) {
  if (is.null(choices) || length(choices) == 0L) return(0L)
  if (!is.list(choices)) return(length(choices))
  sum(vapply(choices, function(v) {
    # `phs_tree_group` is structural-only, children are leaves
    if (inherits(v, "phs_tree_group")) count_tree_leaves(v$children)
    else if (is.list(v))               count_tree_leaves(v)
    else                               length(v)
  }, integer(1)))
}


#' Build tree-select HTML for the \code{phs-tree-select} custom component
#'
#' @description
#' Renders a nested list of choices as a hierarchical tree of
#' \code{<li>} nodes, suitable for the \code{.phs-tree-select} custom
#' component. Two render modes:
#'
#' \describe{
#'   \item{\code{mode = "multi"} (default)}{Multi-select. Branches render as
#'     collapsible groups with a checkbox for select-all-descendants; leaves
#'     render as checkable options. Native multi-select semantics.}
#'   \item{\code{mode = "single"}}{Single-select. Leaves render as
#'     \code{role="option"} rows with \code{aria-selected} (no checkbox glyph).
#'     Click-to-select replaces the current selection (mutual exclusion is
#'     native to the listbox role). The chrome (trigger button + dropdown
#'     panel + search) is shared with \code{"multi"} so the visual
#'     padding / sizing / colours don't drift between the two modes.
#'     Single-select expects a flat (non-hierarchical) choice list -
#'     branches are not supported in this mode and are rendered as
#'     a non-interactive heading (informational only).}
#' }
#'
#' Shared by the unified \code{materialise.phs_input_select} (tree mode) and
#' the legacy form \code{materialise.phs_input_select}. Kept as a pure HTML
#' builder: no Shiny, no namespace injection.
#'
#' @param tree Nested list. List-valued elements are branches; atomic
#'   elements are leaves. Names become display labels.
#' @param input_id Fully-qualified input id (used for accessible ids /
#'   associations, not for Shiny input registration).
#' @param selected Character vector of pre-selected leaf values. For
#'   \code{mode = "single"} only the first value is honoured (a single-
#'   select can hold one selection).
#' @param depth Integer. Current depth level (0 for the top call).
#' @param max_expand Integer. Maximum depth to auto-expand. Nodes at
#'   greater depth render collapsed.
#' @param mode Character. \code{"multi"} (default) or \code{"single"}.
#'
#' @return An htmltools \code{tagList} of \code{<li>} tree nodes.
#' @keywords internal
build_tree_html <- function(tree, input_id, selected, depth = 0,
                            max_expand = 1,
                            mode = c("multi", "single")) {
  mode       <- match.arg(mode)
  tree_names <- names(tree)

  items <- lapply(seq_along(tree), function(i) {
    value <- tree[[i]]

    # `phs_tree_group` is a labelled, non-selectable heading. Wrapping the
    # heading in a .phs-tree-row keeps the layout primitive consistent
    # across every node type - a row holds the line of UI (chevron,
    # label, checkbox), the children <ul> stacks below.
    if (inherits(value, "phs_tree_group")) {
      group_children <- value$children
      if (is.null(names(group_children))) {
        group_children <- stats::setNames(
          group_children,
          vapply(group_children, function(ch) {
            if (inherits(ch, "phs_tree_group")) ch$label
            else if (is.character(ch) && length(ch) == 1L) ch
            else ""
          }, character(1))
        )
      }
      child_items <- build_tree_html(
        group_children, input_id, selected, depth,
        max_expand, mode = mode
      )
      return(htmltools::tags$li(
        class = "phs-tree-node phs-tree-group",
        role  = "presentation",
        htmltools::tags$div(
          class = "phs-tree-row",
          htmltools::tags$span(
            class = "phs-tree-label phs-tree-label--group",
            value$label
          )
        ),
        htmltools::tags$ul(
          class = "phs-tree-group-children",
          role  = "presentation",
          child_items
        )
      ))
    }

    label <- if (!is.null(tree_names) && nzchar(tree_names[i])) {
      tree_names[i]
    } else if (is.character(value)) {
      value
    } else {
      paste0("Item ", i)
    }

    if (is.list(value) && length(value) > 0) {
      # Multi-select: chevron + label with checkbox on the right (full-row
      # click target). Single-select: render as a non-selectable heading
      # without a chevron - the user picks a leaf, so expand/collapse of
      # a parent has no semantic meaning and a chevron next to a heading
      # reads as a misleading affordance.
      is_single  <- identical(mode, "single")
      is_expanded <- if (is_single) TRUE else depth < max_expand
      row_children <- if (is_single) {
        list(
          htmltools::tags$span(
            class = "phs-tree-label phs-tree-label--heading",
            label
          )
        )
      } else {
        list(
          htmltools::tags$span(
            class = "phs-tree-toggle",
            bsicons::bs_icon("chevron-down")
          ),
          htmltools::tags$label(
            class = "phs-tree-label",
            htmltools::tags$span(class = "phs-tree-label-text", label),
            htmltools::tags$input(
              type  = "checkbox",
              class = "phs-tree-checkbox",
              value = label
            )
          )
        )
      }
      htmltools::tags$li(
        class = "phs-tree-node phs-tree-branch",
        role = "treeitem",
        `aria-expanded` = tolower(is_expanded),
        htmltools::tags$div(class = "phs-tree-row", row_children),
        htmltools::tags$ul(
          class = "phs-tree-children",
          role = "group",
          style = if (!is_expanded) "display: none;" else NULL,
          build_tree_html(value, input_id, selected, depth + 1,
                          max_expand, mode = mode)
        )
      )
    } else {
      leaf_value <- if (is.character(value)) value else label

      if (identical(mode, "single")) {
        is_selected <- length(selected) > 0L &&
          identical(as.character(leaf_value), as.character(selected[[1L]]))
        htmltools::tags$li(
          class            = "phs-tree-node phs-tree-leaf phs-tree-leaf--option",
          role             = "option",
          `data-value`     = leaf_value,
          `aria-selected`  = if (is_selected) "true" else "false",
          htmltools::tags$div(
            class = "phs-tree-row",
            htmltools::tags$span(class = "phs-tree-label", label)
          )
        )
      } else {
        is_checked <- leaf_value %in% selected
        htmltools::tags$li(
          class = "phs-tree-node phs-tree-leaf",
          role = "treeitem",
          htmltools::tags$div(
            class = "phs-tree-row",
            htmltools::tags$label(
              class = "phs-tree-label",
              htmltools::tags$span(class = "phs-tree-label-text", label),
              htmltools::tags$input(
                type = "checkbox",
                class = "phs-tree-checkbox",
                value = leaf_value,
                checked = if (is_checked) NA else NULL
              )
            )
          )
        )
      }
    }
  })

  htmltools::tagList(items)
}


#' Build the inner \code{.phs-tree-select} component
#'
#' @description
#' Constructs the branded select-with-tree control: a trigger \code{<button>}
#' plus a hidden panel containing a \code{role="tree"} checkbox hierarchy.
#' Shared by the primitive \code{materialise.phs_input_select} (tree mode) and
#' the filter \code{materialise.phs_filter_select} so both render the same
#' component; each caller wraps this inner tag in its own label/error stack.
#'
#' @param x A select descriptor carrying \code{id}, \code{label}, \code{choices},
#'   \code{selected}, \code{multiple}, optional \code{all_option},
#'   \code{placeholder}, \code{search}, \code{expand_level}, \code{max_select}.
#'   Accepts both \code{phs_input_select} (tree mode) and
#'   \code{phs_filter_select}. Missing tree-specific fields default to: no
#'   search box, expand first level only, no selection limit.
#' @param ns Namespace function.
#' @param label_id Id of the external \code{<label>} element, wired to the
#'   trigger button and tree via \code{aria-labelledby}.
#'
#' @return An htmltools \code{<div>} containing the full tree-select control.
#' @keywords internal
build_tree_select_inner <- function(x, ns, label_id) {
  choices <- x$choices %||% list()

  # Normalise the choice shape into a uniform list-of-(leaf or sub-list) tree
  # so build_tree_html can iterate without reasoning about shape.
  #
  # Three input shapes:
  #   flat    -> atomic vector       e.g. c("A","B")
  #   grouped -> list of atomics     e.g. list(N = c("L","B"), S = "A")
  #   tree    -> nested list         e.g. list(N = list("L","B"))
  #
  # After normalisation each element is either a single-character leaf or a
  # named list of children. build_tree_html's branch test (is.list(value))
  # then suffices.
  mode <- detect_select_mode(x$choices)

  # Step 1: top-level vector -> named list of leaves.
  if (!is.list(choices)) {
    choices <- if (!is.null(names(choices))) {
      as.list(choices)
    } else {
      stats::setNames(as.list(choices), as.character(choices))
    }
  }

  # Step 2: grouped shape -> convert each atomic-vector branch into a
  # named list of leaves. Without this, an atomic vector at depth 1 hits
  # build_tree_html's leaf path with `value` of length > 1, which errors
  # on `is_checked` / leaf-value resolution.
  if (identical(mode, "grouped")) {
    choices <- lapply(choices, function(v) {
      if (is.list(v)) return(v)
      vc  <- as.character(v)
      nms <- names(v)
      if (is.null(nms)) nms <- vc
      nms[!nzchar(nms)] <- vc[!nzchar(nms)]
      stats::setNames(as.list(unname(vc)), nms)
    })
  }

  # Multi-select with all_option: wrap the existing choices under a tree
  # branch named after the all_option label. Native phs-tree-select
  # parent <-> children semantics handle the "branch checked = all leaves
  # checked = no filter" interaction; no sentinel value is required.
  if (!is.null(x$all_option) && isTRUE(x$multiple)) {
    choices <- stats::setNames(list(choices), x$all_option)
  }

  selected_vals <- if (!is.null(x$selected)) as.character(x$selected) else character(0L)
  max_expand    <- as.integer(x$expand_level %||% 1L)
  tree_mode     <- if (isTRUE(x$multiple)) "multi" else "single"
  tree_html     <- build_tree_html(choices, ns(x$id), selected_vals,
                                   depth = 0L, max_expand = max_expand,
                                   mode  = tree_mode)

  placeholder <- x$placeholder %||% "Select\u2026"

  # Search box auto-suppression: short lists don't need a filter \u2014 the
  # checklist is already scannable. The threshold (5 leaves) keeps the
  # affordance for genuinely long lists (health boards, specialties)
  # without cluttering small selects (e.g. a 4-item Product Type).
  # An app producer passing `search = FALSE` always wins (forced-hide); the
  # default `search = TRUE` becomes "show iff list is long enough".
  show_search <- isTRUE(x$search) && count_tree_leaves(choices) > 5L

  # Single-select uses listbox semantics (each leaf is role="option");
  # multi-select keeps tree semantics. The outer chrome 
  # (trigger + panel + search) is shared so visual sizing / spacing stays 
  # identical between modes.
  tree_role <- if (identical(tree_mode, "single")) "listbox" else "tree"
  multiselectable_attr <- if (identical(tree_mode, "single")) {
    NULL
  } else if (isTRUE(x$multiple)) {
    "true"
  } else {
    "false"
  }

  container_attrs <- list(
    class              = "phs-tree-select",
    id                 = ns(x$id),
    `data-input-id`    = ns(x$id),
    `data-placeholder` = placeholder,
    `data-mode`        = tree_mode
  )
  if (!isTRUE(x$multiple)) {
    container_attrs[["data-max-select"]] <- "1"
  } else if (!is.null(x$max_select)) {
    container_attrs[["data-max-select"]] <- as.character(x$max_select)
    if (isTRUE(x$max_select_counter)) {
      container_attrs[["data-max-select-counter"]] <- "true"
    }
  }
  if (isTRUE(x$multi_level)) {
    # `data-multi-level` is the client-side switch for level-constrained
    # selection. The JS handler reads it and, when a freshly-checked
    # item's depth differs from the current active level, clears every
    # other selection before honouring the new one. Combined with
    # `max_select`, the cap is enforced within the active level.
    container_attrs[["data-multi-level"]] <- "true"
  }
  do.call(htmltools::tags$div, c(container_attrs, list(
    htmltools::tags$button(
      class             = "phs-tree-select-trigger form-select",
      type              = "button",
      `aria-haspopup`   = tree_role,
      `aria-expanded`   = "false",
      `aria-labelledby` = label_id,
      htmltools::tags$span(class = "phs-tree-select-display", placeholder)
    ),
    htmltools::tags$div(
      class        = "phs-tree-select-panel",
      hidden       = NA,
      `aria-label` = paste(x$label, "options"),
      if (show_search) {
        htmltools::tags$input(
          type         = "text",
          class        = "phs-tree-select-search form-control form-control-sm",
          placeholder  = "Search\u2026",
          `aria-label` = paste("Search", x$label)
        )
      },
      htmltools::tags$div(
        class                  = "phs-tree-select-tree",
        role                   = tree_role,
        `aria-multiselectable` = multiselectable_attr,
        `aria-labelledby`      = label_id,
        tree_html
      )
    )
  )))
}


# ==============================================================================
# build_scoped_select_inner
# ==============================================================================

# Look up the value choices at a given level for a scoped descriptor.
# Reads from the pre-computed `level_choices` list, both wide- and lookup-format
# modes populate it the same way.
.scoped_values_at <- function(x, level) {
  vals <- x$level_choices[[level]]
  if (is.null(vals)) character(0) else as.character(vals)
}

# Synthesise a descriptor-shaped list that `build_tree_select_inner()` can
# consume. We intentionally do not pass through the full constructor -
# build_tree_select_inner only reads the fields it needs, so a thin list
# is sufficient and keeps this helper internal.
.scoped_inner_desc <- function(id, choices, selected, multiple, search,
                                placeholder = NULL, all_option = NULL) {
  list(
    id          = id,
    label       = NULL,
    choices     = choices,
    selected    = selected,
    multiple    = isTRUE(multiple),
    all_option  = all_option,
    search      = isTRUE(search),
    placeholder = placeholder
  )
}


# Compute (value_choices, initial_selected) for the value-side dropdown
# at a given level. Centralises the empty-value-list fallback so the
# initial render and the level-change observer can't disagree.
#
# Rule: always prepend the all_label (filter spec value = NULL).
.scoped_value_choice_set <- function(x, level, current_selection = NULL) {
  values         <- .scoped_values_at(x, level)
  value_choices  <- c(x$all_label, values)
  selected       <- if (!is.null(current_selection) &&
                        current_selection %in% values) {
    current_selection
  } else {
    x$all_label
  }
  list(choices = value_choices, selected = selected)
}


#' Build the inner \code{.phs-scoped-select} compound (level + value)
#'
#' @description
#' Constructs the level + value compound used by
#' \code{\link{phs_filter_select_scoped}()} and
#' \code{\link{phs_input_select_scoped}()}. Renders a \code{<fieldset>}
#' wrapping two horizontally-connected tree-select controls with an
#' arrow connector between them, plus an ARIA live region the server
#' updates when the value choices change.
#'
#' @param x A scoped-select descriptor carrying \code{id}, \code{label},
#'   \code{level_choices}, \code{selected_level}, \code{selected_value},
#'   \code{all_label}, \code{top_level}, \code{multiple}, \code{search},
#'   \code{level_label}, \code{value_label}.
#' @param ns Namespace function.
#' @param label_id Id of the \code{<legend>} element.
#'
#' @return An htmltools \code{<fieldset>} containing the full compound.
#' @keywords internal
build_scoped_select_inner <- function(x, ns, label_id) {
  level_id   <- paste0(x$id, "_level")
  value_id   <- paste0(x$id, "_value")
  value_slot <- paste0(x$id, "_value_slot")
  live_id    <- paste0(x$id, "_live")

  # Level dropdown: ordered list of level labels (including the
  # synthesised top_level.
  level_labels  <- names(x$level_choices)
  level_choices <- stats::setNames(level_labels, level_labels)
  level_desc <- .scoped_inner_desc(
    id          = level_id,
    choices     = level_choices,
    selected    = x$selected_level,
    multiple    = FALSE,
    search      = FALSE,
    placeholder = NULL
  )

  # Initial value dropdown: choices = all_label + real values at the
  # selected level. Selecting all_label resolves to value = NULL
  # (no row restriction) in the filter spec.
  value_set <- .scoped_value_choice_set(x, x$selected_level,
                                        current_selection = x$selected_value)
  initial_selected <- value_set$selected
  value_desc <- .scoped_inner_desc(
    id          = value_id,
    choices     = value_set$choices,
    selected    = initial_selected,
    multiple    = x$multiple,
    search      = x$search,
    placeholder = NULL,
    all_option  = if (isTRUE(x$multiple)) x$all_label else NULL
  )

  # Initial value-select markup is built inline so the compound is
  # interactive on first paint. The materialise() server function uses
  # `insertUI` / `removeUI` to swap this slot when the user changes the
  # level. Wrapping the inline render in the same `.phs-scoped-select-
  # value-slot` div the server will target keeps the swap stable.
  initial_value_ui <- build_tree_select_inner(value_desc, ns, label_id)

  # Label layout policy:
  #   * level_label + value_label both set -> render per-input labels
  #     above each sub-control, legend is visually hidden (kept for
  #     screen readers as the fieldset's accessible name).
  #   * Otherwise -> legend shown normally, sub-controls get aria-label
  #     for screen reader nuance.
  per_input_labels <- !is.null(x$level_label) && !is.null(x$value_label)
  legend_class     <- if (per_input_labels) "visually-hidden" else NULL

  level_sub_label_id <- ns(paste0(x$id, "_level_label"))
  value_sub_label_id <- ns(paste0(x$id, "_value_label"))

  htmltools::tags$fieldset(
    class               = "phs-scoped-select",
    `data-scoped-id`    = ns(x$id),
    `data-scoped-level` = ns(level_id),
    `data-scoped-value` = ns(value_id),
    `data-scoped-live`  = ns(live_id),
    htmltools::tags$legend(id = label_id, class = legend_class, x$label),
    htmltools::tags$div(
      class = "phs-scoped-select-pair",
      htmltools::tags$div(
        class        = "phs-scoped-select-level",
        `aria-label` = if (per_input_labels) NULL else "Level",
        if (per_input_labels) {
          htmltools::tags$label(
            id    = level_sub_label_id,
            class = "phs-scoped-select-sub-label",
            `for` = ns(level_id),
            x$level_label
          )
        },
        build_tree_select_inner(level_desc, ns,
                                if (per_input_labels) level_sub_label_id else label_id)
      ),
      htmltools::tags$span(
        class         = "phs-scoped-select-arrow",
        `aria-hidden` = "true",
        "\u2192"
      ),
      htmltools::tags$div(
        id           = ns(value_slot),
        class        = "phs-scoped-select-value phs-scoped-select-value-slot",
        `aria-label` = if (per_input_labels) NULL else "Value",
        if (per_input_labels) {
          htmltools::tags$label(
            id    = value_sub_label_id,
            class = "phs-scoped-select-sub-label",
            `for` = ns(value_id),
            x$value_label
          )
        },
        initial_value_ui
      )
    ),
    # ARIA live region: the materialise server pushes a short status
    # message when the value choices change so keyboard / screen-reader
    # users hear about the update instead of silently navigating into a
    # fresh list.
    htmltools::tags$div(
      id            = ns(live_id),
      class         = "phs-scoped-select-live visually-hidden",
      `aria-live`   = "polite",
      `aria-atomic` = "true"
    )
  )
}
