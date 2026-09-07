#' Modal dialogues
#'
#' @description
#' Functions for displaying feedback to users: modal dialogues and confirmation
#' dialogues. These are server-side functions that trigger client-side UI
#' elements via Shiny's modal system.
#'
#' @noRd
NULL


# ==============================================================================
# Modal dialogues
# ==============================================================================

#' Show a modal dialogue
#'
#' @description
#' Displays a modal dialogue with a title, body content, and optional footer
#' actions. Wraps \code{shiny::showModal()} with PHS styling and
#' accessibility attributes.
#'
#' @param title Character. Modal title.
#' @param body Character or \code{htmltools::tag}. Body content. Character
#'   strings are rendered as paragraph text.
#' @param footer UI content for the modal footer. Defaults to a close button.
#'   Use \code{NULL} for no footer.
#' @param size Character. One of \code{"sm"}, \code{"md"}, \code{"lg"}.
#'   Defaults to \code{"md"}.
#' @param easy_close Logical. Allow dismissal by clicking outside or pressing
#'   Escape. Defaults to \code{TRUE}.
#' @param session Shiny session object.
#'
#' @keywords internal
#' @noRd
#'
#' @examples
#' \dontrun{
#' phs_modal(
#'   title = "About this data",
#'   body = "Data sourced from the PHS Open Data platform.",
#'   size = "lg"
#' )
#' }
phs_modal <- function(title,
                      body,
                      footer = phs_modal_close_button(),
                      size = c("md", "sm", "lg"),
                      easy_close = TRUE,
                      session = shiny::getDefaultReactiveDomain()) {
  size <- match.arg(size)
  validate_string(title, "title")
  if (is.null(session)) {
    stop("phs_modal() must be called from within a Shiny server function",
      call. = FALSE
    )
  }

  # Convert character body to paragraph tag
  if (is.character(body)) {
    body <- htmltools::tags$p(body)
  }

  modal <- shiny::modalDialog(
    body,
    title = htmltools::tags$span(class = "phs-modal-title", title),
    footer = footer,
    size = size,
    easyClose = easy_close
  )

  # Add PHS class for styling
  modal <- htmltools::tagQuery(modal)$
    find(".modal-content")$
    addClass("phs-modal")$
    allTags()

  shiny::showModal(modal, session = session)

  invisible(NULL)
}


#' Close button for modal footer
#'
#' @description
#' Creates a styled close button for use in modal footers.
#'
#' @param label Character. Button label. Defaults to \code{"Close"}.
#'
#' @return An \code{htmltools::tag}.
#' @keywords internal
#' @noRd
phs_modal_close_button <- function(label = "Close") {
  shiny::modalButton(label)
}


# ==============================================================================
# Confirmation dialogues
# ==============================================================================

#' Show a confirmation dialogue
#'
#' @description
#' Displays a modal asking the user to confirm or cancel an action.
#' The confirmation and cancel results are returned via Shiny input bindings.
#'
#' @param title Character. Dialogue title.
#' @param body Character or \code{htmltools::tag}. Dialogue body describing
#'   what will happen.
#' @param confirm_label Character. Confirm button label. Defaults to
#'   \code{"Confirm"}.
#' @param cancel_label Character. Cancel button label. Defaults to
#'   \code{"Cancel"}.
#' @param confirm_theme Character. One of \code{"primary"}, \code{"danger"},
#'   \code{"warning"}. Controls confirm button styling. Defaults to
#'   \code{"danger"} since confirmations typically guard destructive actions.
#' @param id Character. Input ID for the confirmation result. The server
#'   can observe \code{input[[id]]} which will be \code{TRUE} on confirm.
#' @param session Shiny session object.
#'
#' @keywords internal
#' @noRd
#'
#' @examples
#' \dontrun{
#' # Show confirmation
#' phs_confirm(
#'   title = "Delete Product",
#'   body = "Are you sure? This cannot be undone.",
#'   confirm_label = "Delete",
#'   id = "confirm_delete"
#' )
#'
#' # Observe result
#' observeEvent(input$confirm_delete, {
#'   # User confirmed - proceed with deletion
#' })
#' }
phs_confirm <- function(title,
                        body,
                        confirm_label = "Confirm",
                        cancel_label = "Cancel",
                        confirm_theme = c("danger", "primary", "warning"),
                        id = "phs_confirm",
                        session = shiny::getDefaultReactiveDomain()) {
  confirm_theme <- match.arg(confirm_theme)
  validate_string(title, "title")
  validate_string(confirm_label, "confirm_label")
  validate_string(cancel_label, "cancel_label")
  validate_string(id, "id")
  if (is.null(session)) {
    stop("phs_confirm() must be called from within a Shiny server function",
      call. = FALSE
    )
  }

  ns <- session$ns

  if (is.character(body)) {
    body <- htmltools::tags$p(body)
  }

  btn_class <- switch(confirm_theme,
    "danger"  = "btn-danger",
    "warning" = "btn-warning",
    "primary" = "btn-primary"
  )

  footer <- htmltools::tagList(
    shiny::modalButton(cancel_label),
    shiny::actionButton(
      ns(id),
      confirm_label,
      class = paste("btn", btn_class, "phs-confirm-btn"),
      onclick = paste0(
        "Shiny.setInputValue(this.id, true, {priority: 'event'}); ",
        "$(this).closest('.modal').modal('hide');"
      )
    )
  )

  modal <- shiny::modalDialog(
    body,
    title = htmltools::tags$span(class = "phs-modal-title", title),
    footer = footer,
    size = "m",
    easyClose = FALSE
  )

  modal <- htmltools::tagQuery(modal)$
    find(".modal-content")$
    addClass("phs-modal phs-confirm-dialog")$
    allTags()

  shiny::showModal(modal, session = session)

  invisible(NULL)
}


#' htmlDependency for form validation JS
#'
#' @return An \code{htmltools::htmlDependency} for the form validation script.
#' @keywords internal
phs_form_validation_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-form-validation",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-form-validation.js",
    all_files = FALSE
  )
}

#' htmlDependency for select input JS
#'
#' @return An \code{htmltools::htmlDependency} for the select input binding.
#' @keywords internal
phs_select_input_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-select-input",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-select-input.js",
    all_files = FALSE
  )
}
