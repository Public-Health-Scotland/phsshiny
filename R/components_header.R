#' PHS Application Header (Persistent, Internal)
#'
#' @description
#' Creates the persistent application header displayed once across all pages,
#' placed between the skip link and optional banner in the navbar header slot.
#' Shows app title (as a styled div, not h1), optional subtitle, publication
#' date, and publication type badge.
#'
#' The title uses a \code{<div>} (not \code{<h1>}) because page headings own
#' the H1 role.
#'
#' @param title Character. Application title.
#' @param subtitle Character or \code{NULL}. Optional subtitle (shown on home
#'   page only; hidden on other pages via JS class toggle).
#' @param publication_date Character or \code{NULL}. Publication date string
#'   (shown on home page only).
#' @param publication_type Character or \code{NULL}. Publication type badge text.
#' @param badge_type Character. Badge display type: \code{"text"} (default) or
#'   \code{"image"}.
#' @param badge_image Character or \code{NULL}. Image path when
#'   \code{badge_type = "image"}.
#' @param home_tab_id Character. The nav value of the home page tab. Used by
#'   JS to toggle the \code{phs-app-header--home} class when switching tabs.
#'   Default: \code{"home"}.
#'
#' @return An \code{htmltools} tag representing the persistent app header.
#' @keywords internal
phs_app_header_internal <- function(title, subtitle = NULL,
                                     publication_date = NULL,
                                     publication_type = NULL,
                                     badge_type = "text",
                                     badge_image = NULL,
                                     home_tab_id = "home") {
  validate_string(title, "title")
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_string(publication_date, "publication_date", allow_null = TRUE)
  validate_string(publication_type, "publication_type", allow_null = TRUE)
  validate_choice(badge_type, "badge_type", c("text", "image"))
  validate_string(badge_image, "badge_image", allow_null = TRUE)

  # Format publication date if provided
  date_display <- if (!is.null(publication_date)) {
    formatted <- format_publication_date(publication_date)
    htmltools::tags$div(
      class = "phs-app-date",
      formatted
    )
  } else {
    NULL
  }

  # Left column: app title (div), subtitle, date
  left_content <- htmltools::tags$div(
    class = "phs-app-header-left",
    htmltools::tags$div(
      class = "phs-app-title",
      title
    ),
    if (!is.null(subtitle)) {
      htmltools::tags$div(
        class = "phs-app-subtitle",
        subtitle
      )
    } else {
      NULL
    },
    date_display
  )

  # Right column: badge (text or image)
  right_content <- if (badge_type == "image" && !is.null(badge_image)) {
    htmltools::tags$div(
      class = "phs-header-right",
      htmltools::tags$img(
        src = badge_image,
        class = "phs-header-type-badge-image",
        alt = publication_type %||% "Publication badge"
      )
    )
  } else if (badge_type == "text" && !is.null(publication_type)) {
    htmltools::tags$div(
      class = "phs-header-right",
      htmltools::tags$div(
        class = "phs-header-type-badge",
        publication_type
      )
    )
  } else {
    NULL
  }

  # The home page is always active on initial load, so start with --home class.
  # The router JS toggles this class when the active tab changes.
  htmltools::tags$div(
    class = "phs-app-header phs-app-header--home",
    `data-home-tab` = home_tab_id,
    htmltools::tags$div(
      class = "phs-app-header-inner",
      htmltools::tags$div(
        class = "phs-app-header-content",
        left_content,
        right_content
      )
    )
  )
}

#' Format Publication Date
#' @keywords internal
format_publication_date <- function(date_string) {
  tryCatch({
    date_obj <- as.Date(date_string)
    format(date_obj, "%d %B %Y")  # e.g., "15 June 2024"
  }, error = function(e) {
    date_string  # Return as-is if parsing fails
  })
}


#' PHS Header Dependency
#' @keywords internal
phs_header_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-header",
    version = utils::packageVersion("phsshiny"),
    package = "phsshiny",
    src = "www/js",
    script = "phs-header.js"
  )
}
