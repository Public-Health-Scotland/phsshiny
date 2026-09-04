#' Create a link to another page in the app
#'
#' @description
#' Builds a link that switches to another page of the application without
#' a full reload. The link carries the target page id, and the app's
#' navigation script handles the click.
#'
#' The usual place for a link is inside prose, so pass the result to
#' \code{\link{phs_text}()} as one of its pieces. It cannot be given
#' directly to \code{\link{phs_page}()} or \code{\link{phs_section}()},
#' which only accept content descriptors. Inside your own Shiny UI, for
#' example within \code{\link{phs_custom}()}, use it like any other tag.
#'
#' @param label Character. The link text displayed to the user.
#' @param target_id Character. Id of the target page, for example
#'   \code{"accessibility"} or \code{"about-data"}. Pages nested under a
#'   topic join their ids with two underscores, for example
#'   \code{"vaccination_uptake__flu"}.
#' @param class Character or \code{NULL}. Additional CSS classes.
#'
#' @return An \code{htmltools} anchor tag that also carries the class
#'   \code{phs_internal_link}, which is how \code{phs_text()} tells it
#'   apart from other tags.
#'
#' @examples
#' \dontrun{
#' # Inside a sentence in a text block
#' phs_text(
#'   "Read the ",
#'   phs_internal_link("accessibility statement", "accessibility"),
#'   " before publishing."
#' )
#'
#' # Inside your own UI
#' phs_custom(ui = htmltools::tags$p(
#'   phs_internal_link("About this data", "about-data")
#' ))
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

  link <- htmltools::tags$a(
    href = "#",
    onclick = sprintf(
      "Shiny.setInputValue('%s', '%s', {priority: 'event'}); return false;",
      NAV_GOTO_INPUT, target_id
    ),
    `data-phs-link-to` = target_id,
    class = css_class,
    label
  )

  # The marker class lets phs_text() accept this link and nothing else that
  # happens to be a tag. htmltools still renders it as a plain anchor.
  class(link) <- c("phs_internal_link", class(link))
  link
}
