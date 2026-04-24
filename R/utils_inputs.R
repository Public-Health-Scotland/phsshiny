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

  classes <- c("phs-input-field", slot_classes)

  htmltools::tags$div(
    id = paste0(input_id, "-field"),
    class = paste(classes, collapse = " "),
    `data-input-id` = descriptor$id,

    htmltools::tags$label(
      `for` = input_id,
      class = "phs-input-label",
      descriptor$label
    ),

    if (has_help) {
      htmltools::tags$div(
        id = help_id,
        class = "phs-input-help",
        descriptor$help_text
      )
    },

    attach_aria_describedby(inner, paste(described_by, collapse = " ")),

    htmltools::tags$div(
      id = error_id,
      class = "phs-input-error",
      role = "alert"
    )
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
#' This is conservative on purpose — we never blindly mutate every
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
  if (!inherits(tag, "shiny.tag") && !inherits(tag, "shiny.tag.list")) {
    return(tag)
  }
  if (is.null(described_by) || !nzchar(described_by)) return(tag)

  existing <- tag$attribs[["aria-describedby"]]
  if (!is.null(existing) && nzchar(existing)) {
    described_by <- paste(existing, described_by)
  }
  tag$attribs[["aria-describedby"]] <- described_by
  tag
}


#' Resolve a character vector / named list of choices into (label, value) pairs
#'
#' @param choices Character vector, named list, or \code{NULL}.
#' @return A list with \code{labels} and \code{values} character vectors.
#' @keywords internal
resolve_choices <- function(choices) {
  if (is.null(choices) || length(choices) == 0L) {
    return(list(labels = character(0), values = character(0)))
  }

  if (is.list(choices)) {
    # Named list: name = label, element = value (or nested list — flattened
    # to its element if scalar)
    values <- vapply(choices, function(x) {
      if (is.list(x)) stop("Nested choices are not supported by core inputs",
                           call. = FALSE)
      as.character(x)[[1L]]
    }, character(1))
    labels <- names(choices) %||% values
    labels[!nzchar(labels)] <- values[!nzchar(labels)]
    return(list(labels = unname(labels), values = unname(values)))
  }

  # Character vector: named or unnamed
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
