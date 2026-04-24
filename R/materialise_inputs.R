#' Materialise Core Input Descriptors
#'
#' @description
#' S3 methods that convert \code{phs_input_*} descriptors into Shiny UI
#' tags. Each method returns a \code{list(ui, server)} pair, matching the
#' contract of every other \code{materialise()} method in phsshiny.
#'
#' Core inputs do not produce server-side observers themselves — they are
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
  inner <- shiny::textAreaInput(
    inputId = ns(x$id),
    label = NULL,
    value = x$value %||% "",
    placeholder = x$placeholder,
    rows = x$rows,
    width = "100%"
  )
  list(ui = build_input_wrapper(x, ns, inner), server = NULL)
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

  # Default to "all selected" if caller didn't specify — matches the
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
  resolved <- resolve_choices(x$choices)
  choices_named <- stats::setNames(resolved$values, resolved$labels)

  if (!is.null(x$all_option) && isTRUE(x$multiple)) {
    # Prepend the synthetic "all" sentinel. Consumers that care about
    # treating "all" as "no filter applied" look for this constant.
    sentinel <- PHS_FILTER_ALL_SENTINEL
    choices_named <- c(stats::setNames(sentinel, x$all_option), choices_named)
  }

  inner <- shiny::selectizeInput(
    inputId = ns(x$id),
    label = NULL,
    choices = choices_named,
    selected = x$selected,
    multiple = x$multiple,
    width = "100%",
    options = list(
      placeholder = x$placeholder %||% "Select\u2026",
      plugins = if (isTRUE(x$multiple)) list("remove_button") else list()
    )
  )

  list(
    ui = build_input_wrapper(x, ns, inner,
                             slot_classes = "phs-input-field--select"),
    server = NULL
  )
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
materialise.phs_input_date_range <- function(x, ns = shiny::NS(NULL),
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
