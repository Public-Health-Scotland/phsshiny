#' Materialise Form Descriptors
#'
#' @description
#' S3 methods that convert form descriptor objects into Shiny UI elements
#' and server functions. Extends the materialise generic for the form system.
#'
#' @name materialise-form
#' @keywords internal
NULL


# ==============================================================================
# phs_form -> complete form with validation and submission
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_form <- function(x, ns = shiny::NS(NULL),
                                 context = list(), ...) {
  # UI namespace: fully qualified for HTML id attributes
  form_ns <- shiny::NS(ns(x$id))
  # Server namespace: module-relative for input/output references
  # (the server runs inside a parent moduleServer where input is already scoped)
  srv_ns <- shiny::NS(x$id)

  # Detect multi-step form
  has_steps <- any(vapply(x$children, inherits, logical(1), "phs_form_step"))

  # Materialise all children
  children_results <- lapply(seq_along(x$children), function(i) {
    materialise(
      x$children[[i]],
      ns = form_ns,
      context = c(context, list(form_id = x$id, child_index = i))
    )
  })

  child_uis <- lapply(children_results, function(r) r$ui)

  # Build form body
  form_body <- if (has_steps) {
    build_step_form_ui(child_uis, x$children, form_ns)
  } else {
    # Separate field content from the action bar so the responsive width
    # constraint (applied via .phs-form-content) does not affect action buttons.
    is_actions <- vapply(x$children, inherits, logical(1), "phs_form_actions")
    htmltools::tagList(
      htmltools::tags$div(class = "phs-form-content", child_uis[!is_actions]),
      child_uis[is_actions]
    )
  }

  # Build form UI
  ui <- htmltools::tags$div(
    class = "phs-form-container",

    # The form itself
    htmltools::tags$form(
      id = form_ns("form"),
      class = "phs-form",
      novalidate = NA,
      `aria-label` = x$title %||% paste("Form:", x$id),

      # Form heading
      if (!is.null(x$title)) {
        htmltools::tags$h3(class = "phs-form-heading", x$title)
      },

      # Form description
      if (!is.null(x$description)) {
        htmltools::tags$p(class = "phs-form-description", x$description)
      },

      # Error summary (populated on validation failure)
      shiny::uiOutput(form_ns("error_summary")),

      # Review banner: shown after "Review form" from the success view.
      # Always in the DOM; CSS .phs-form--review makes it visible and
      # hides the submit button so the form is effectively read-only.
      htmltools::tags$div(
        class = "phs-form-review-banner",
        `aria-live` = "polite",
        bsicons::bs_icon("info-circle"),
        htmltools::tags$span("You are reviewing your submitted form."),
        htmltools::tags$button(
          id = form_ns("start_new"),
          class = "btn btn-sm btn-outline-primary action-button ms-auto",
          type = "button",
          `data-val` = 0,
          "Start new submission"
        )
      ),

      # Form body (inputs or step wizard)
      form_body
    ),

    # Success view wrapper: hidden initially, shown by JS after a successful
    # submission. Placed outside <form> so it fully replaces the form visually.
    htmltools::tags$div(
      class = "phs-form-success-wrapper",
      style = "display:none;",
      shiny::uiOutput(form_ns("success_view"))
    )
  )

  # Capture descriptor for server closure
  form_descriptor <- x

  # Build server
  server_func <- function(input, output, session) {
    # Run child servers (for complex inputs like tree_select)
    child_servers <- Filter(
      Negate(is.null),
      lapply(children_results, function(r) r$server)
    )
    for (srv in child_servers) {
      srv(input, output, session)
    }

    # Resolve any function-based field values on startup
    shiny::observe({
      resolve_function_values(session, srv_ns, form_descriptor$children)
    }) |> shiny::bindEvent(TRUE, once = TRUE)

    # Multi-step state
    if (has_steps) {
      step_count <- sum(vapply(form_descriptor$children, inherits, logical(1), "phs_form_step"))
      current_step <- shiny::reactiveVal(1L)
      # Track the furthest step reached — allows forward navigation after going back
      max_visited_step <- shiny::reactiveVal(1L)

      shiny::observeEvent(input[[srv_ns("step_next")]], {
        # Validate current step before advancing
        step_children <- form_descriptor$children[[current_step()]]$children
        values <- collect_form_values(input, step_children, ns = srv_ns)
        errors <- validate_form_fields(values, step_children)

        if (length(errors) == 0 && current_step() < step_count) {
          current_step(current_step() + 1L)
          max_visited_step(max(max_visited_step(), current_step()))
          session$sendCustomMessage("phs-form-show-step", list(
            formId = form_ns("form"),      # Fully qualified for JS DOM lookup
            step = current_step() - 1L,   # JS uses 0-based index
            maxVisited = max_visited_step() - 1L
          ))
        } else if (length(errors) > 0) {
          show_field_errors(errors, form_ns, session)
        }
      })

      shiny::observeEvent(input[[srv_ns("step_prev")]], {
        if (current_step() > 1L) {
          current_step(current_step() - 1L)
          session$sendCustomMessage("phs-form-show-step", list(
            formId = form_ns("form"),
            step = current_step() - 1L,
            maxVisited = max_visited_step() - 1L
          ))
        }
      })

      # Handle step indicator click — allow navigation to any previously visited step
      shiny::observeEvent(input[[srv_ns("step_goto")]], {
        target <- as.integer(input[[srv_ns("step_goto")]])
        if (!is.na(target) && target >= 1L && target <= step_count &&
            target <= max_visited_step()) {
          current_step(target)
          session$sendCustomMessage("phs-form-show-step", list(
            formId = form_ns("form"),
            step = current_step() - 1L,
            maxVisited = max_visited_step() - 1L
          ))
        }
      })
    }

    # Handle form submission
    shiny::observeEvent(input[[srv_ns("submit")]], {
      values <- collect_form_values(input, form_descriptor$children, ns = srv_ns)
      errors <- validate_form(values, form_descriptor$children, form_descriptor$validation)

      # Clear previous errors
      output[[srv_ns("error_summary")]] <- shiny::renderUI(NULL)
      session$sendCustomMessage("phs-form-clear-errors", list(
        formId = form_ns("form")
      ))

      if (length(errors) > 0) {
        # Show inline errors — error summary and field-level highlighting.
        # No toast: the inline summary + scroll is sufficient and more accessible.
        output[[srv_ns("error_summary")]] <- shiny::renderUI({
          build_error_summary(errors, ns = form_ns, children = form_descriptor$children)
        })
        show_field_errors(errors, form_ns, session)
        session$sendCustomMessage("phs-form-scroll-to-errors", list(
          formId = form_ns("form")
        ))
      } else {
        # Signal submitting state: JS disables the button and shows a spinner.
        # This fires immediately on the client before R finishes processing.
        session$sendCustomMessage("phs-form-set-submitting", list(
          formId = form_ns("form")
        ))

        result <- tryCatch(
          {
            dispatch_submit(form_descriptor$on_submit, values, session, "submit")
            TRUE
          },
          error = function(e) e
        )

        if (isTRUE(result)) {
          output[[srv_ns("success_view")]] <- shiny::renderUI({
            build_form_success_ui(
              title   = form_descriptor$success_title %||% "Submission complete",
              message = form_descriptor$success_message %||%
                "Your form has been submitted successfully.",
              ns      = form_ns
            )
          })
          session$sendCustomMessage("phs-form-show-success", list(
            formId = form_ns("form")
          ))
        } else {
          # Submission threw an error: clear loading state and show the error inline
          session$sendCustomMessage("phs-form-clear-submitting", list(
            formId = form_ns("form")
          ))
          output[[srv_ns("error_summary")]] <- shiny::renderUI({
            htmltools::tags$div(
              class = "phs-form-error-summary",
              role = "alert",
              `aria-live` = "assertive",
              htmltools::tags$p(
                class = "phs-form-error-heading",
                paste("Submission failed:", conditionMessage(result))
              )
            )
          })
        }
      }
    })

    # Handle reset — show confirmation dialog first (destructive action)
    shiny::observeEvent(input[[srv_ns("reset")]], {
      phs_confirm(
        id = srv_ns("reset_confirm"),
        title = "Clear form?",
        body = "This will remove all data you have entered and cannot be undone.",
        confirm_label = "Clear form",
        cancel_label = "Cancel",
        confirm_theme = "danger",
        session = session
      )
    })

    shiny::observeEvent(input[[srv_ns("reset_confirm")]], {
      shiny::removeModal()
      update_form_inputs(session, srv_ns, list(), form_descriptor$children)
      resolve_function_values(session, srv_ns, form_descriptor$children)
      output[[srv_ns("error_summary")]] <- shiny::renderUI(NULL)
      session$sendCustomMessage("phs-form-clear-errors", list(
        formId = form_ns("form")
      ))
    })

    # "Review form" from success view: show the filled form in read-only review mode.
    # The submit button is hidden via CSS .phs-form--review; the review banner appears.
    shiny::observeEvent(input[[srv_ns("success_review")]], {
      session$sendCustomMessage("phs-form-show-review", list(
        formId = form_ns("form")
      ))
    })

    # Shared reset helper (inline — avoid unnecessary extraction)
    do_form_reset <- function() {
      output[[srv_ns("success_view")]] <- shiny::renderUI(NULL)
      update_form_inputs(session, srv_ns, list(), form_descriptor$children)
      resolve_function_values(session, srv_ns, form_descriptor$children)
      output[[srv_ns("error_summary")]] <- shiny::renderUI(NULL)
      session$sendCustomMessage("phs-form-clear-errors", list(formId = form_ns("form")))
      if (has_steps) {
        current_step(1L)
        max_visited_step(1L)
        session$sendCustomMessage("phs-form-show-step", list(
          formId = form_ns("form"), step = 0L, maxVisited = 0L
        ))
      }
      session$sendCustomMessage("phs-form-show-form", list(
        formId = form_ns("form")
      ))
    }

    # "Submit a new form" from success view
    shiny::observeEvent(input[[srv_ns("success_new")]], {
      do_form_reset()
    })

    # "Start new submission" from the review banner
    shiny::observeEvent(input[[srv_ns("start_new")]], {
      do_form_reset()
    })
  }

  list(ui = ui, server = server_func)
}


#' Build the in-form success view rendered after a successful submission
#'
#' @param title Character. Success heading.
#' @param message Character. Success body text.
#' @param ns Namespace function (form_ns — used for button IDs).
#' @return An htmltools tag.
#' @keywords internal
build_form_success_ui <- function(title, message, ns) {
  htmltools::tags$div(
    class = "phs-form-success",
    htmltools::tags$div(
      class = "phs-form-success-icon",
      bsicons::bs_icon("check-circle-fill")
    ),
    htmltools::tags$h3(
      class = "phs-form-success-title",
      tabindex = "-1",
      title
    ),
    htmltools::tags$p(class = "phs-form-success-message", message),
    htmltools::tags$div(
      class = "phs-form-success-actions",
      htmltools::tags$button(
        id = ns("success_review"),
        class = "btn btn-outline-secondary action-button",
        type = "button",
        `data-val` = 0,
        bsicons::bs_icon("eye"), " Review form"
      ),
      htmltools::tags$button(
        id = ns("success_new"),
        class = "btn btn-primary action-button",
        type = "button",
        `data-val` = 0,
        bsicons::bs_icon("plus-circle"), " Submit a new form"
      )
    )
  )
}


#' Send field error state to client
#' @keywords internal
show_field_errors <- function(errors, form_ns, session) {
  # Build namespaced error map for the JS handler
  ns_errors <- stats::setNames(
    as.list(unlist(errors)),
    vapply(names(errors), form_ns, character(1))
  )

  session$sendCustomMessage("phs-form-field-errors", list(
    errors = ns_errors,
    formId = form_ns("form")
  ))
}


# ==============================================================================
# Step form UI builder
# ==============================================================================

#' Build multi-step form UI
#'
#' @description
#' Assembles the multi-step wizard layout with:
#' \itemize{
#'   \item Clickable progress tracker (step indicator bar)
#'   \item Step panels (all in DOM, visibility toggled by JS)
#'   \item Integrated navigation: Previous + Next on non-final steps,
#'         Previous + Submit on the final step
#' }
#'
#' Non-step children like \code{phs_form_actions} are consumed for their
#' submit/reset configuration but not rendered separately.
#'
#' @keywords internal
build_step_form_ui <- function(child_uis, children, form_ns) {
  step_indices <- which(vapply(children, inherits, logical(1), "phs_form_step"))
  step_count <- length(step_indices)

  # Extract submit configuration from phs_form_actions (if present)
  actions_idx <- which(vapply(children, inherits, logical(1), "phs_form_actions"))
  actions_desc <- if (length(actions_idx) > 0) children[[actions_idx[[1]]]] else NULL
  submit_label <- actions_desc$submit_label %||% "Submit"
  submit_icon <- actions_desc$submit_icon
  reset_label <- actions_desc$reset_label

  # Step indicator (clickable progress tracker)
  step_titles <- vapply(children[step_indices], function(s) s$title, character(1))
  step_icons <- lapply(children[step_indices], function(s) s$icon)

  step_indicator <- htmltools::tags$nav(
    class = "phs-form-step-indicator",
    `aria-label` = "Form progress",
    htmltools::tags$ol(
      class = "phs-form-steps",
      `data-form-id` = form_ns("form"),
      lapply(seq_along(step_titles), function(i) {
        htmltools::tags$li(
          class = paste("phs-form-step-item",
                        if (i == 1) "phs-form-step-item--active" else ""),
          `data-step` = i,
          `aria-current` = if (i == 1) "step" else NULL,
          role = "button",
          tabindex = "0",
          title = step_titles[[i]],
          htmltools::tags$span(
            class = "phs-form-step-marker",
            if (!is.null(step_icons[[i]])) {
              bsicons::bs_icon(step_icons[[i]])
            } else {
              as.character(i)
            }
          ),
          htmltools::tags$span(class = "phs-form-step-label", step_titles[[i]])
        )
      })
    )
  )

  # Step panels (all rendered, visibility toggled by JS)
  step_panels <- htmltools::tagList(
    lapply(seq_along(step_indices), function(i) {
      idx <- step_indices[[i]]
      htmltools::tags$div(
        class = paste("phs-form-step-panel",
                      if (i == 1) "phs-form-step-panel--active" else ""),
        `data-step` = i,
        role = "region",
        `aria-label` = step_titles[[i]],
        # Wrap field content so the responsive width constraint applies here
        # only — the step indicator and step nav remain full width as siblings.
        htmltools::tags$div(class = "phs-form-content", child_uis[[idx]])
      )
    })
  )

  # Integrated navigation bar (Previous + Next/Submit)
  submit_content <- if (!is.null(submit_icon)) {
    htmltools::tagList(submit_label, " ", bsicons::bs_icon(submit_icon))
  } else {
    submit_label
  }

  step_nav <- htmltools::tags$div(
    class = "phs-form-step-nav",

    # Reset button (optional, always visible)
    if (!is.null(reset_label)) {
      htmltools::tags$button(
        id = form_ns("reset"),
        class = "btn btn-outline-secondary action-button phs-form-btn-reset",
        type = "button",
        `data-val` = 0,
        reset_label
      )
    },

    # Spacer to push navigation buttons to the right
    htmltools::tags$div(class = "phs-form-step-nav-spacer"),

    # Previous button (hidden on step 1)
    htmltools::tags$button(
      id = form_ns("step_prev"),
      class = "btn btn-secondary action-button phs-form-step-prev",
      type = "button",
      `data-val` = 0,
      style = "display: none;",
      bsicons::bs_icon("arrow-left"),
      " Previous"
    ),

    # Next button (visible on non-final steps)
    htmltools::tags$button(
      id = form_ns("step_next"),
      class = "btn btn-primary action-button phs-form-step-next",
      type = "button",
      `data-val` = 0,
      "Next ",
      bsicons::bs_icon("arrow-right")
    ),

    # Submit button (hidden until final step)
    htmltools::tags$button(
      id = form_ns("submit"),
      class = "btn btn-primary action-button phs-form-btn-submit",
      type = "button",
      `data-val` = 0,
      style = "display: none;",
      submit_content
    )
  )

  htmltools::tagList(
    step_indicator,
    step_panels,
    step_nav
  )
}


# ==============================================================================
# Form composite materialise
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_composite_input <- function(x, ns = shiny::NS(NULL),
                                            context = list(), ...) {
  # Materialise children
  child_results <- lapply(x$children, function(child) {
    materialise(child, ns = ns, context = context)
  })

  child_uis <- lapply(child_results, function(r) r$ui)

  # Apply layout
  content <- if (x$layout == "columns") {
    bslib::layout_columns(
      col_widths = rep(12L %/% x$columns, x$columns),
      !!!child_uis
    )
  } else {
    htmltools::tagList(child_uis)
  }

  ui <- htmltools::tags$fieldset(
    class = "phs-form-composite",
    htmltools::tags$legend(class = "phs-form-composite-label", x$label),
    content
  )

  ui <- wrap_conditional_visibility(ui, x, ns)

  # Compose child servers
  combined_server <- compose_servers(child_results)
  list(ui = ui, server = combined_server)
}


# ==============================================================================
# Form structural materialise methods
# ==============================================================================

#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_form_section <- function(x, ns = shiny::NS(NULL),
                                         context = list(), ...) {
  child_results <- lapply(x$children, function(child) {
    materialise(child, ns = ns, context = context)
  })

  child_uis <- lapply(child_results, function(r) r$ui)

  ui <- htmltools::tags$fieldset(
    class = "phs-form-section",
    htmltools::tags$legend(class = "phs-form-section-title", x$title),
    if (!is.null(x$description)) {
      htmltools::tags$p(class = "phs-form-section-description", x$description)
    },
    htmltools::tagList(child_uis)
  )

  combined_server <- compose_servers(child_results)
  list(ui = ui, server = combined_server)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_form_step <- function(x, ns = shiny::NS(NULL),
                                      context = list(), ...) {
  child_results <- lapply(x$children, function(child) {
    materialise(child, ns = ns, context = context)
  })

  child_uis <- lapply(child_results, function(r) r$ui)

  ui <- htmltools::tagList(
    if (!is.null(x$description)) {
      htmltools::tags$p(class = "phs-form-step-description", x$description)
    },
    htmltools::tagList(child_uis)
  )

  combined_server <- compose_servers(child_results)
  list(ui = ui, server = combined_server)
}


#' @rdname materialise
#' @keywords internal
#' @export
materialise.phs_form_actions <- function(x, ns = shiny::NS(NULL),
                                         context = list(), ...) {
  form_ns <- ns  # Already in form namespace

  align_class <- switch(x$align,
    "left" = "justify-content-start",
    "center" = "justify-content-center",
    "right" = "justify-content-end"
  )

  buttons <- list()

  # Reset button (leftmost if present)
  if (!is.null(x$reset_label)) {
    buttons <- c(buttons, list(
      htmltools::tags$button(
        id = form_ns("reset"),
        class = "btn btn-outline-secondary action-button phs-form-btn-reset",
        type = "button",
        `data-val` = 0,
        x$reset_label
      )
    ))
  }

  # Submit button
  submit_content <- if (!is.null(x$submit_icon)) {
    htmltools::tagList(
      x$submit_label,
      " ",
      bsicons::bs_icon(x$submit_icon)
    )
  } else {
    x$submit_label
  }

  buttons <- c(buttons, list(
    htmltools::tags$button(
      id = form_ns("submit"),
      class = "btn btn-primary action-button phs-form-btn-submit",
      type = "button",
      `data-val` = 0,
      submit_content
    )
  ))

  ui <- htmltools::tags$div(
    class = paste("phs-form-actions d-flex gap-2", align_class),
    htmltools::tagList(buttons)
  )

  list(ui = ui, server = NULL)
}

