#' Create a dashboard page descriptor
#'
#' @description
#' A \code{phs_dashboard} is a sibling of \code{\link{phs_page}()} intended
#' for \code{\link{phs_data_explorer}()} apps. Where \code{phs_page} stacks
#' sections vertically in a single reading column, a dashboard places
#' sections on a 12-column CSS grid - sections control their own width via
#' the \code{width} argument on \code{\link{phs_section}}. Dashboards
#' inherit the same compact header and rhythm as content pages, so
#' navigating between page-mode and dashboard-mode tabs feels continuous.
#'
#' Dashboards may also be used inside a \code{\link{phs_publication}()}
#' (e.g. an interactive companion to a release), while pages may also appear
#' inside a \code{phs_data_explorer} (e.g. a long-form methodology page).
#' The package does not enforce strict mode separation. However, more 
#' specific layouts/subtypes may be developed over time to meet specific needs.
#'
#' @param title Character. Page title shown in the navbar tab and used as
#'   the dashboard's H1.
#' @param ... \code{phs_section} (or other \code{phs_content}) descriptors
#'   that make up the dashboard body. Sections place themselves on the
#'   dashboard grid via the \code{width} argument; see
#'   \code{\link{phs_section}}.
#' @param id Character or \code{NULL}. Stable page id for routing
#'   (\code{#/<id>}). Auto-generated from \code{title} when \code{NULL}.
#' @param icon Character or \code{NULL}. \pkg{bsicons} icon name shown
#'   beside the navbar tab title.
#' @param subtitle Character or \code{NULL}. Short context line shown in
#'   the dashboard header below the title.
#' @param controls A \code{\link{phs_control_panel}} descriptor or
#'   \code{NULL}/\code{FALSE}. Same semantics as
#'   \code{\link{phs_page}(controls = ...)}: \code{NULL} renders an implicit
#'   panel if the app declared \code{global_controls}; \code{FALSE} opts out.
#' @param compact_charts Logical. When \code{TRUE}, every
#'   \code{\link{phs_chart}} on this dashboard collapses its filter panel,
#'   Chart/Data toggle and download button(s) into a "Controls" dropdown
#'   that's closed by default. The "Filtered by:" caption stays
#'   visible at all times for governance / transparency. Individual
#'   charts can override with \code{phs_chart(collapsible_controls = ...)}.
#'   Use this to recover vertical space on dashboards where charts share
#'   tight tile widths and the at-a-glance view matters more than
#'   immediate visibility of every control. Default: \code{FALSE}.
#'
#' @return An object of class
#'   \code{c("phs_dashboard", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' phs_dashboard("Cardiovascular surveillance",
#'   subtitle = "Q4 2025, provisional",
#'   icon = "heart-pulse",
#'   # Headerless KPI strip across the full row.
#'   phs_section(layout = "columns", columns = 4,
#'     phs_kpi(title = "Admissions",      value = 12402),
#'     phs_kpi(title = "Mortality / 100k", value = 146),
#'     phs_kpi(title = "Bed days",        value = 87211),
#'     phs_kpi(title = "Average stay (days)", value = 7.0)
#'   ),
#'   # 8/4 split: trend chart + companion donut.
#'   phs_section("Trend",         width = "two-thirds", phs_chart(...)),
#'   phs_section("By health board", width = "third",     phs_chart(...))
#' )
#' }
#'
#' @seealso \code{\link{phs_page}()}, \code{\link{phs_section}()},
#'   \code{\link{phs_data_explorer}()}
#'
#' @family pages
#' @export
phs_dashboard <- function(title, ..., id = NULL, icon = NULL,
                          subtitle = NULL, controls = NULL,
                          compact_charts = FALSE) {
  validate_string(title, "title")
  validate_string(icon, "icon", allow_null = TRUE)
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_logical(compact_charts, "compact_charts")
  if (!is.null(id)) {
    validate_html_id(id, "id")
  }

  # Same controls semantics as phs_page() - share the validation branch so
  # the two descriptors stay interchangeable from the user's perspective.
  if (!is.null(controls) && !isFALSE(controls) &&
      !inherits(controls, "phs_control_panel")) {
    assert_that(
      FALSE,
      sprintf(
        "controls must be NULL, FALSE, or a phs_control_panel() descriptor, not '%s'",
        paste(class(controls), collapse = "/")
      )
    )
  }

  children <- list(...)
  for (i in seq_along(children)) {
    assert_that(
      inherits(children[[i]], "phs_content"),
      sprintf(
        paste0(
          "Item %d in dashboard '%s' must be a content descriptor ",
          "(phs_section, phs_chart, phs_kpi, etc.), not '%s'."
        ),
        i, title, paste(class(children[[i]]), collapse = "/")
      )
    )
  }

  structure(
    list(
      title          = title,
      children       = children,
      icon           = icon,
      id             = id,
      subtitle       = subtitle,
      controls       = controls,
      compact_charts = isTRUE(compact_charts)
    ),
    class = c("phs_dashboard", "phs_content")
  )
}
