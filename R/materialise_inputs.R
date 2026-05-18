#' Materialise Core Input Descriptors
#'
#' @description
#' S3 methods that convert \code{phs_input_*} descriptors into Shiny UI
#' tags. Each method returns a \code{list(ui, server)} pair, matching the
#' contract of every other \code{materialise()} method in phsshiny.
#'
#' Core inputs do not produce server-side observers themselves - they are
#' passive controls with no validation, conditional visibility, or
#' cross-field logic. The \code{server} slot is therefore \code{NULL} for
#' every core input. Consumers (forms, filters) attach their own observers
#' around the materialised UI using the descriptor id.
#'
#' @name materialise-inputs
#' @keywords internal
NULL


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_text <- function(x, ns = shiny::NS(NULL),
                                       context = list(), ...) {
  inner <- shiny::textInput(
    inputId = ns(x$id),
    label = NULL,
    value = x$value %||% "",
    placeholder = x$placeholder,
    width = x$width %||% "100%"
  )
  list(ui = build_input_wrapper(x, ns, inner), server = NULL)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_textarea <- function(x, ns = shiny::NS(NULL),
                                           context = list(), ...) {
  static_value <- if (is.function(x$value)) "" else x$value %||% ""

  inner <- shiny::textAreaInput(
    inputId = ns(x$id),
    label = NULL,
    value = static_value,
    placeholder = x$placeholder,
    rows = x$rows,
    width = "100%"
  )

  # A max_length() rule drives a live "n / N" counter beneath the field.
  # phs-form.js reads data-max / data-input to tick the counter on input.
  max_len <- NULL
  if (!is.null(x$rules)) {
    for (rule in x$rules) {
      if (identical(rule$type, "max_length")) {
        max_len <- rule$value
        break
      }
    }
  }

  inner_with_counter <- if (!is.null(max_len)) {
    htmltools::tagList(
      inner,
      htmltools::tags$div(
        class        = "phs-form-char-count",
        `data-max`   = max_len,
        `data-input` = ns(x$id),
        sprintf("0 / %d", max_len)
      )
    )
  } else {
    inner
  }

  list(ui = build_input_wrapper(x, ns, inner_with_counter), server = NULL)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_number <- function(x, ns = shiny::NS(NULL),
                                         context = list(), ...) {
  inner <- shiny::numericInput(
    inputId = ns(x$id),
    label = NULL,
    value = x$value,
    min = x$min,
    max = x$max,
    step = x$step,
    width = "100%"
  )
  list(ui = build_input_wrapper(x, ns, inner), server = NULL)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_checkbox <- function(x, ns = shiny::NS(NULL),
                                           context = list(), ...) {
  # A single checkbox carries its own inline <label> via shiny::checkboxInput().
  # Duplicating it through build_input_wrapper()'s outer <label> would
  # produce two labels in the a11y tree, so we render a minimal wrapper
  # (field id + error region) and let the inline label do the work.
  inner <- shiny::checkboxInput(
    inputId = ns(x$id),
    label = x$label,
    value = x$value %||% FALSE
  )

  input_id <- ns(x$id)
  has_help <- !is.null(x$help_text) && nzchar(x$help_text)

  ui <- htmltools::tags$div(
    id = paste0(input_id, "-field"),
    class = "phs-input-field phs-input-field--checkbox",
    `data-input-id` = x$id,
    inner,
    if (has_help) {
      htmltools::tags$div(
        id = paste0(input_id, "-help"),
        class = "phs-input-help",
        x$help_text
      )
    },
    htmltools::tags$div(
      id = paste0(input_id, "-error"),
      class = "phs-input-error",
      role = "alert"
    )
  )

  list(ui = ui, server = NULL)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_checkbox_group <- function(x, ns = shiny::NS(NULL),
                                                 context = list(), ...) {
  resolved <- resolve_choices(x$choices)
  choices_named <- stats::setNames(resolved$values, resolved$labels)

  # Default to "all selected" if caller didn't specify - matches the
  # filter-system default-state semantics.
  selected <- x$selected
  if (is.null(selected)) selected <- resolved$values

  inner_input <- shiny::checkboxGroupInput(
    inputId = ns(x$id),
    label = NULL,
    choices = choices_named,
    selected = selected,
    inline = x$inline
  )

  if (isTRUE(x$show_select_all)) {
    actions <- htmltools::tags$div(
      class = "phs-input-checkbox-actions",
      htmltools::tags$button(
        type = "button",
        class = "btn btn-sm btn-link phs-input-checkbox-select-all",
        `data-target` = ns(x$id),
        "Select all"
      ),
      htmltools::tags$button(
        type = "button",
        class = "btn btn-sm btn-link phs-input-checkbox-deselect-all",
        `data-target` = ns(x$id),
        "Deselect all"
      )
    )
    inner <- htmltools::tagList(actions, inner_input)
  } else {
    inner <- inner_input
  }

  list(
    ui = build_input_wrapper(x, ns, inner,
                             slot_classes = "phs-input-field--checkbox-group"),
    server = NULL
  )
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_select <- function(x, ns = shiny::NS(NULL),
                                         context = list(), ...) {
  # Single rendering path: every select shape (flat / grouped / tree) flows
  # through materialise_select_tree, which delegates to build_tree_select_inner
  # for choice-shape normalisation.
  materialise_select_tree(x, ns)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_select_scoped <- function(x, ns = shiny::NS(NULL),
                                                 context = list(), ...) {
  # The scoped compound is its own renderer: a <fieldset> with a level
  # dropdown, arrow, and value dropdown.
  label_id <- ns(paste0(x$id, "_legend"))
  inner    <- build_scoped_select_inner(x, ns, label_id)

  level_id   <- paste0(x$id, "_level")
  value_id   <- paste0(x$id, "_value")
  value_slot <- paste0(x$id, "_value_slot")
  live_id    <- paste0(x$id, "_live")

  server <- function(input, output, session) {
    shiny::observeEvent(input[[level_id]], {
      new_level_raw <- input[[level_id]]
      new_level <- if (length(new_level_raw) == 0L) "" else as.character(new_level_raw[[1L]])
      if (!nzchar(new_level)) return()
      new_values <- sort(unique(stats::na.omit(
        x$data[[x$value_column]][x$data[[x$level_column]] == new_level]
      )))

      # Aggregate prepended as a selectable choice (matches materialise.phs_filter_select_scoped).
      value_choices <- if (isTRUE(x$include_all)) c(x$all_label, new_values) else new_values

      value_desc <- list(
        id          = value_id,
        label       = NULL,
        choices     = value_choices,
        selected    = if (isTRUE(x$include_all)) x$all_label
                      else if (length(value_choices) > 0L) value_choices[[1L]]
                      else NULL,
        multiple    = x$multiple,
        all_option  = if (isTRUE(x$include_all) && isTRUE(x$multiple)) x$all_label
                      else NULL,
        search      = x$search,
        placeholder = NULL
      )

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

      level_label <- unname(x$levels[[new_level]]) %||% new_level
      session$sendCustomMessage("phs_scoped_select_live", list(
        live_id = ns(live_id),
        message = sprintf("Showing %d %s value%s",
                          length(new_values), level_label,
                          if (length(new_values) == 1L) "" else "s")
      ))
    }, ignoreInit = TRUE)
  }

  list(ui = inner, server = server)
}


# Tree-select custom component -------------------------------------------------
# Renders the `.phs-tree-select` control: a trigger button + dropdown panel
# containing a role="tree" of nested checkboxes. Client-side binding in
# inst/www/js/phs-select-input.js.

materialise_select_tree <- function(x, ns) {
  label_id <- paste0(ns(x$id), "-label")

  # When max_select is set on a multi-select and the app producer supplied no 
  # help text, surface progress as "N / M selected".
  if (isTRUE(x$multiple) && !is.null(x$max_select) &&
      (is.null(x$help_text) || !nzchar(x$help_text))) {
    x$help_text <- sprintf("0 / %d selected", x$max_select)
    x$max_select_counter <- TRUE
  }

  inner <- build_tree_select_inner(x, ns, label_id)

  # Tree-select's external label is the button's accessible name (via
  # aria-labelledby).
  list(
    ui = build_tree_select_wrapper(x, ns, inner, label_id),
    server = NULL
  )
}


# Tree-select wrapper. Mirrors build_input_wrapper so tree-select inputs share every 
# affordance with other inputs. The single divergence: the <label> here carries 
# `id=label_id` (no `for`) because the inner trigger is a <button> wired via 
# aria-labelledby. A `for=input_id` would be a dead reference 
# (no <input id=input_id> exists).
build_tree_select_wrapper <- function(descriptor, ns, inner, label_id) {
  input_id <- ns(descriptor$id)
  help_id  <- paste0(input_id, "-help")
  error_id <- paste0(input_id, "-error")
  has_help <- !is.null(descriptor$help_text) && nzchar(descriptor$help_text)

  described_by <- paste(c(if (has_help) help_id, error_id), collapse = " ")

  is_required <- FALSE
  if (!is.null(descriptor$rules)) {
    is_required <- any(vapply(descriptor$rules, function(r) {
      identical(r$type, "required") && is.null(r$when)
    }, logical(1)))
  }

  data_rules <- if (!is.null(descriptor$rules)) {
    rules_to_client_json(descriptor$rules)
  } else {
    NULL
  }

  wrapper_attrs <- list(
    id = paste0(input_id, "-field"),
    class = "phs-input-field phs-form-field phs-input-field--select phs-input-field--tree",
    `data-field-id` = descriptor$id,
    `data-input-id` = descriptor$id
  )
  if (!is.null(data_rules)) {
    wrapper_attrs[["data-rules"]] <- data_rules
  }

  field <- do.call(htmltools::tags$div, c(wrapper_attrs, list(
    htmltools::tags$label(
      id    = label_id,
      class = "phs-input-label phs-form-label",
      descriptor$label,
      if (is_required) {
        htmltools::tags$span(
          class         = "phs-form-required",
          `aria-hidden` = "true",
          " *"
        )
      }
    ),

    if (has_help) {
      htmltools::tags$div(
        id    = help_id,
        class = "phs-input-help phs-form-help",
        descriptor$help_text
      )
    },

    attach_aria_describedby(inner, described_by),

    htmltools::tags$div(
      id    = error_id,
      class = "phs-input-error phs-form-field-error",
      role  = "alert"
    )
  )))

  wrap_conditional_visibility(field, descriptor, ns)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_date <- function(x, ns = shiny::NS(NULL),
                                       context = list(), ...) {
  inner <- shiny::dateInput(
    inputId = ns(x$id),
    label = NULL,
    value = x$value,
    min = x$min,
    max = x$max,
    width = "100%"
  )
  list(
    ui = build_input_wrapper(x, ns, inner,
                             slot_classes = "phs-input-field--date"),
    server = NULL
  )
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_range_date <- function(x, ns = shiny::NS(NULL),
                                             context = list(), ...) {
  inner <- shiny::dateRangeInput(
    inputId = ns(x$id),
    label = NULL,
    start = x$start,
    end = x$end,
    min = x$min,
    max = x$max,
    separator = " \u2013 ",
    width = "100%"
  )
  list(
    ui = build_input_wrapper(x, ns, inner,
                             slot_classes = "phs-input-field--date-range"),
    server = NULL
  )
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_input_range <- function(x, ns = shiny::NS(NULL),
                                        context = list(), ...) {
  inner <- shiny::sliderInput(
    inputId = ns(x$id),
    label = NULL,
    min = x$min,
    max = x$max,
    value = x$value,
    step = x$step,
    width = "100%"
  )
  list(
    ui = build_input_wrapper(x, ns, inner,
                             slot_classes = "phs-input-field--range"),
    server = NULL
  )
}
