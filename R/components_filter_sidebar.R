# Filter sidebar and component toolbar markup
#
# Page and global filters render in a sidebar landmark beside the page
# content, one fieldset per scope. Component filters render as a toolbar in
# their card, so a control that changes one card is never mistaken for a
# page filter. Behaviour (collapse, drawer, counts, group reset) lives in
# inst/www/js/phs-filter-sidebar.js.


#' The filter sidebar
#'
#' @param ns Namespace function of the page.
#' @param groups List of fieldsets from \code{build_filter_group()}.
#' @param footer Tag from \code{build_filter_footer()}.
#' @param announcer The live region tag that announces filter changes.
#'
#' @return An \code{<aside>} tag with the sidebar script attached.
#' @keywords internal
build_filter_sidebar <- function(ns, groups, footer, announcer) {
  sidebar_id <- ns("filter_sidebar")
  title_id <- paste0(sidebar_id, "_title")
  htmltools::tagList(
    htmltools::tags$aside(
      id = sidebar_id,
      class = "phs-filter-sidebar",
      `aria-labelledby` = title_id,
      # The collapsed tab is a separate button so that, collapsed, the
      # sidebar is one control reading "Filters" with its active count.
      htmltools::tags$button(
        type = "button",
        class = "phs-filter-sidebar__tab",
        `aria-expanded` = "false",
        `aria-controls` = sidebar_id,
        htmltools::tags$span(class = "phs-filter-sidebar__tab-text", "Filters"),
        htmltools::tags$span(class = "phs-filter-sidebar__count phs-hidden")
      ),
      htmltools::tags$div(
        class = "phs-filter-sidebar__header",
        htmltools::tags$h2(
          id = title_id, class = "phs-filter-sidebar__title", tabindex = "-1",
          "Filters",
          htmltools::tags$span(class = "phs-filter-sidebar__count phs-hidden")
        ),
        htmltools::tags$button(
          type = "button",
          class = "btn btn-sm btn-link phs-filter-sidebar__hide",
          `aria-expanded` = "true",
          `aria-controls` = sidebar_id,
          htmltools::tags$span(class = "phs-filter-sidebar__hide-text", "Hide filters"),
          htmltools::tags$span(class = "phs-filter-sidebar__close-text phs-hidden", "Close"),
          bsicons::bs_icon("chevron-double-right")
        )
      ),
      htmltools::tags$div(class = "phs-filter-sidebar__body", groups),
      footer,
      announcer
    ),
    phs_filter_sidebar_dependency()
  )
}


#' One scope group in the sidebar
#'
#' @param ns Namespace function of the page.
#' @param key Character. Group key sent with the group reset, for example
#'   \code{"global"} or \code{"page"}.
#' @param label Character. The legend.
#' @param description Character or \code{NULL}. A second line under the
#'   legend saying what the group applies to.
#' @param items List of wrapped filter tags.
#' @param extra Optional tag placed after the items (the "Edit filters" menu).
#'
#' @return A \code{<fieldset>} tag.
#' @keywords internal
build_filter_group <- function(ns, key, label, description = NULL, items,
                               extra = NULL) {
  # The legend must be a direct child of the fieldset, immediately after
  # the fieldset's opening tag, or it is not recognised as the fieldset's
  # caption and the group name drops out of the accessibility tree. It
  # carries the group name but is not the visible copy. Visually-hidden
  # keeps it readable to a screen reader while taking no space in the
  # layout, so it cannot affect how anything else in the group lines up.
  # A group name can wrap onto more than one line (for example a section
  # filter's "Section: Admissions by health board"), so the visible copy
  # is an ordinary span, marked aria-hidden so it is not announced a
  # second time, laid out with the reset button as plain flex siblings in
  # the heading row below. Two elements doing this job, rather than one
  # legend trying to be both the accessible name and the visual heading,
  # is what keeps the reset button aligned with the name regardless of
  # how many lines the name takes.
  htmltools::tags$fieldset(
    id = ns(paste0("group_", key)),
    class = "phs-filter-group",
    `data-group` = key,
    htmltools::tags$legend(class = "phs-filter-group__legend visually-hidden", label),
    htmltools::tags$div(
      class = "phs-filter-group__heading",
      htmltools::tags$span(
        class = "phs-filter-group__name", `aria-hidden` = "true", label
      ),
      htmltools::tags$button(
        type = "button",
        id = ns(paste0("reset_group_", key)),
        class = "btn btn-sm btn-link phs-filter-group__reset d-none",
        `data-shiny-input` = ns("reset_group"),
        `data-group` = key,
        `aria-label` = paste("Reset", label, "filters"),
        "Reset"
      )
    ),
    if (!is.null(description)) {
      htmltools::tags$p(class = "phs-filter-group__description", description)
    },
    htmltools::tags$div(class = "phs-filter-group__items", items),
    extra
  )
}


#' The sidebar footer
#'
#' @param ns Namespace function of the page.
#' @param apply_ui Apply button tag, or \code{NULL} in instant mode.
#' @param reset_ui The "Reset all" group with its confirmation, or
#'   \code{NULL} when the panel holds no filters to reset.
#' @param batch_mode Logical.
#'
#' @return A tag, or \code{NULL} when a panel holds only switches - Apply
#'   and Reset all both act on filters, so there is nothing for the
#'   footer strip to show.
#' @keywords internal
build_filter_footer <- function(ns, apply_ui, reset_ui, batch_mode) {
  if (is.null(apply_ui) && is.null(reset_ui)) {
    return(NULL)
  }
  htmltools::tags$div(
    class = "phs-filter-sidebar__footer",
    if (batch_mode) {
      htmltools::tags$p(
        class = "phs-filter-unsaved phs-hidden",
        bsicons::bs_icon("circle-fill", class = "phs-filter-unsaved__dot"),
        " Unsaved changes"
      )
    },
    htmltools::tags$div(class = "phs-filter-sidebar__actions", reset_ui, apply_ui)
  )
}


#' The button that opens the filter drawer on narrow screens
#' @param sidebar_id Character. The sidebar's id.
#' @return A \code{<button>} tag.
#' @keywords internal
build_filter_drawer_button <- function(sidebar_id) {
  htmltools::tags$button(
    type = "button",
    class = "btn btn-outline-primary phs-filter-drawer-toggle",
    `aria-controls` = sidebar_id,
    `aria-expanded` = "false",
    bsicons::bs_icon("funnel"),
    htmltools::tags$span("Filters"),
    htmltools::tags$span(class = "phs-filter-sidebar__count phs-hidden")
  )
}


#' A component's own controls as a toolbar
#'
#' @param label Character. For example "Chart options".
#' @param inputs List of wrapped filter tags.
#' @param actions Tag holding the reset control, or \code{NULL}.
#' @param announcer The live region tag.
#'
#' @return A tag.
#' @keywords internal
build_component_toolbar <- function(label, inputs, actions, announcer) {
  htmltools::tags$div(
    class = "phs-control-panel phs-control-panel--component phs-component-toolbar",
    role = "group",
    `aria-label` = label,
    htmltools::tags$span(class = "phs-component-toolbar__label", label),
    htmltools::tags$div(class = "phs-control-inputs", inputs),
    actions,
    announcer
  )
}


#' htmlDependency for the filter sidebar script
#' @keywords internal
phs_filter_sidebar_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-filter-sidebar",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-filter-sidebar.js",
    all_files = FALSE
  )
}
