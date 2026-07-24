#' Publication subtypes
#'
#' @description
#' Defined wrappers around \code{\link{phs_publication}()} for the
#' specific UK statistical-publication classifications. Each wrapper fixes
#' \code{metadata$publication_type} to the right label and writes a
#' machine-readable \code{metadata$publication_subtype} key that
#' rendering uses to dispatch on (badge image vs. pill, default development
#' banner, etc).
#'
#' \itemize{
#'   \item \code{\link{phs_accredited_official_stats}()} - for publications
#'     accredited as official statistics by the Office for Statistics
#'     Regulation (OSR). Renders the "accredited official statistics" badge
#'     (image) in the home-page header.
#'   \item \code{\link{phs_official_stats}()} - for official statistics that
#'     are not (yet) accredited. Renders a standardised purple pill labelled
#'     "Official statistics".
#'   \item \code{\link{phs_official_stats_in_dev}()} - for official statistics
#'     in development. Renders a standardised pill plus a development
#'     banner linking to the about-app page.
#' }
#'
#' For any other reporting type, including management information, or ad-hoc
#' releases - use \code{\link{phs_publication}()} directly and supply your own
#' \code{metadata$publication_type} string.
#'
#' @param title Character. Application title.
#' @param subtitle Character or \code{NULL}. App-level subtitle, shown on the
#'   home page header. Also used as the default for \code{metadata$description} 
#'   if not otherwise supplied.
#' @param home_page A \code{\link{phs_home_page}()} descriptor. Required.
#' @param pages List of \code{\link{phs_page}()} or \code{\link{phs_topic}()}
#'   descriptors.
#' @param global_controls A \code{list()} of filter / switch descriptors, or
#'   \code{NULL}. See \code{\link{phs_app}()}.
#' @param metadata Named list. The \code{publication_type} key is set by the
#'   wrapper and cannot be overridden, supplying it here errors. All other
#'   keys (description, contact, etc.) flow through unchanged.
#' @param config List, character, or \code{NULL}. See \code{\link{phs_app}()}.
#' @param theme_mode Logical. Enable the light/dark/auto theme toggle.
#' @param banner A \code{\link{phs_banner}()} object or \code{NULL}.
#'   For \code{phs_official_stats_in_dev()}, defaults to a
#'   \code{phs_banner(type = "development")} that the consumer can override
#'   by supplying their own banner.
#' @param ... Additional arguments forwarded to \code{\link{phs_app}()}.
#'
#' @return A Shiny app object (\code{shiny::shinyApp}).
#'
#' @seealso \code{\link{phs_publication}()}, \code{\link{phs_app}()}
#'
#' @name phs_publication_subtypes
NULL

# Internal: shared subtype dispatch. Validates that the consumer has not
# tried to override the wrapper-fixed publication_type, sets the canonical
# label and machine-readable subtype on metadata, and forwards to phs_publication.
#
# @keywords internal
phs_publication_subtype_app <- function(subtype, label,
                                        title, subtitle = NULL,
                                        home_page, pages = list(),
                                        global_controls = NULL,
                                        metadata = list(), config = NULL,
                                        theme_mode = TRUE, banner = NULL,
                                        ...) {
  validate_string(title, "title")
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_list(metadata, "metadata")
  validate_logical(theme_mode, "theme_mode")

  if (!is.null(metadata[["publication_type"]])) {
    stop(
      sprintf(
        paste0(
          "metadata$publication_type cannot be supplied to ",
          "phs_%s() - the subtype fixes it to %s. ",
          "Use phs_publication() if you need a custom publication type."
        ),
        subtype, dQuote(label, q = FALSE)
      ),
      call. = FALSE
    )
  }

  metadata[["publication_type"]] <- label
  metadata[["publication_subtype"]] <- subtype

  phs_publication(
    title = title,
    subtitle = subtitle,
    home_page = home_page,
    pages = pages,
    global_controls = global_controls,
    metadata = metadata,
    config = config,
    theme_mode = theme_mode,
    banner = banner,
    ...
  )
}

#' Accredited official statistics application
#'
#' Build an accredited official statistics publication. The OSR mark is 
#' rendered right-aligned in the home-page header.
#'
#' @inheritParams phs_publication_subtypes
#'
#' @examples
#' \dontrun{
#' phs_accredited_official_stats(
#'   title = "Childhood Immunisation Statistics",
#'   home_page = phs_home_page(phs_section("Overview", phs_text("..."))),
#'   metadata = list(
#'     publication_date = "2026-03-24"
#'   )
#' )
#' }
#'
#' @family app-builders
#' @export
phs_accredited_official_stats <- function(title, subtitle = NULL,
                                          home_page, pages = list(),
                                          global_controls = NULL,
                                          metadata = list(), config = NULL,
                                          theme_mode = TRUE, banner = NULL,
                                          ...) {
  phs_publication_subtype_app(
    subtype = "accredited_official_stats",
    label = "Accredited official statistics",
    title = title, subtitle = subtitle,
    home_page = home_page, pages = pages,
    global_controls = global_controls,
    metadata = metadata, config = config,
    theme_mode = theme_mode, banner = banner,
    ...
  )
}

#' Official statistics application
#'
#' Build an official statistics publication. Renders a standardised purple 
#' pill in the home-page header.
#'
#' @inheritParams phs_publication_subtypes
#'
#' @examples
#' \dontrun{
#' phs_official_stats(
#'   title = "Early child development",
#'   home_page = phs_home_page(phs_section("Overview", phs_text("..."))),
#'   metadata = list(publication_date = "2026-04-28")
#' )
#' }
#'
#' @family app-builders
#' @export
phs_official_stats <- function(title, subtitle = NULL,
                               home_page, pages = list(),
                               global_controls = NULL,
                               metadata = list(), config = NULL,
                               theme_mode = TRUE, banner = NULL,
                               ...) {
  phs_publication_subtype_app(
    subtype = "official_stats",
    label = "Official statistics",
    title = title, subtitle = subtitle,
    home_page = home_page, pages = pages,
    global_controls = global_controls,
    metadata = metadata, config = config,
    theme_mode = theme_mode, banner = banner,
    ...
  )
}

#' Official statistics in development application
#'
#' Build an official statistics in development publication.
#' Renders the standardised pill plus a development banner linking to the
#' about-app page so users can read about the maturity status. The banner
#' is overrideable: pass \code{banner = phs_banner(...)} to use a custom one,
#' or \code{banner = NULL} (default) to use the auto-injected one.
#'
#' @inheritParams phs_publication_subtypes
#'
#' @examples
#' \dontrun{
#' phs_official_stats_in_dev(
#'   title = "Care home statistics for Scotland",
#'   home_page = phs_home_page(phs_section("Overview", phs_text("..."))),
#'   metadata = list(publication_date = "2026-03-17")
#' )
#' }
#'
#' @family app-builders
#' @export
phs_official_stats_in_dev <- function(title, subtitle = NULL,
                                      home_page, pages = list(),
                                      global_controls = NULL,
                                      metadata = list(), config = NULL,
                                      theme_mode = TRUE, banner = NULL,
                                      ...) {
  if (is.null(banner)) {
    banner <- phs_banner(
      type = "development",
      message = paste0(
        "This publication is in development. ",
        "Read about its status on the About page."
      )
    )
  }
  phs_publication_subtype_app(
    subtype = "official_stats_in_dev",
    label = "Official statistics in development",
    title = title, subtitle = subtitle,
    home_page = home_page, pages = pages,
    global_controls = global_controls,
    metadata = metadata, config = config,
    theme_mode = theme_mode, banner = banner,
    ...
  )
}
