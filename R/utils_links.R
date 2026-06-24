#' Create an internal navigation link
#'
#' @description
#' Generates an anchor tag that navigates to another page or tab within the
#' application. The link uses JavaScript-based tab switching via
#' \code{Shiny.setInputValue()}, targeting the \code{"phs-nav"} navbar.
#'
#' @param label Character. The link text displayed to the user.
#' @param target_id Character. Navigation ID of the target page.
#'   Use the page's nav ID (e.g., \code{"accessibility"},
#'   \code{"vaccine-uptake/flu"}, \code{"about-data"}).
#' @param class Character or \code{NULL}. Additional CSS classes.
#'
#' @return An \code{htmltools} tag (anchor element).
#'
#' @examples
#' \dontrun{
#' # Link to the accessibility page
#' phs_internal_link("View accessibility statement", "accessibility")
#'
#' # Link to a subpage
#' phs_internal_link("See flu data", "vaccination-uptake/flu")
#'
#' # Link to the "About the data" page
#' phs_internal_link("About this data", "about-data")
#' }
#'
#' @family pages
#' @export
phs_internal_link <- function(label, target_id, class = NULL) {
  validate_string(label, "label")
  validate_string(target_id, "target_id")

  css_class <- paste(
    c("phs-internal-link", class),
    collapse = " "
  )

  htmltools::tags$a(
    href = "#",
    onclick = sprintf(
      "Shiny.setInputValue('%s', '%s', {priority: 'event'}); return false;",
      NAV_GOTO_INPUT, target_id
    ),
    `data-phs-link-to` = target_id,
    class = css_class,
    label
  )
}
