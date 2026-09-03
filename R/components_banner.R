#' PHS application banner
#'
#' @description
#' Creates an application-wide banner displayed between navbar and header.
#' Used for notifying users about app status (test version, prerelease,
#' beta, etc.).
#'
#' Pass to app builders via the `banner` parameter:
#' ```r
#' phs_publication(
#'   title = "My App",
#'   banner = phs_banner(type = "test", dismissible = TRUE),
#'   ...
#' )
#' ```
#'
#' @param type Character. Banner type:
#'   - `"test"`: warning banner for test/staging environments
#'   - `"prerelease"`: warning banner for early access/preview
#'   - `"beta"`: info banner for beta testing phase
#'   - `"development"`: info banner for development/demo instances
#'   - `"custom"`: custom styling with user-defined message
#' @param message Character. Banner message text. If NULL, uses default for type.
#' @param dismissible Logical. Allow users to dismiss the banner (no session
#'   persistence). Default FALSE.
#'
#' @return A `phs_banner` object (htmltools tag with special class)
#' @family content
#' @export
#'
#' @examples
#' \dontrun{
#' # Test banner (dismissible)
#' phs_publication(
#'   title = "Test App",
#'   banner = phs_banner(type = "test", dismissible = TRUE)
#' )
#'
#' # Prerelease banner with custom message
#' phs_publication(
#'   title = "Preview App",
#'   banner = phs_banner(
#'     type = "prerelease",
#'     message = "Early access - Final release on 20 Feb 2026"
#'   )
#' )
#'
#' # No banner (default)
#' phs_publication(title = "Production App")
#' }
phs_banner <- function(type = "test",
                       message = NULL,
                       dismissible = FALSE) {
  validate_choice(type, "type", c("test", "prerelease", "beta", "development", "custom"))
  validate_string(message, "message", allow_null = TRUE)
  validate_logical(dismissible, "dismissible")

  # Default messages by type
  default_messages <- list(
    test = "Test version - this is a test environment. Data and functionality may not be accurate.",
    prerelease = paste0(
      "Pre-release Access (PRA) - you are viewing an early access version ",
      "of this application."
    ),
    beta = "Beta version - this application is in beta testing. Please report any issues.",
    development = "Development version - this application is in development."
  )

  # Use default message if none provided
  banner_message <- message %||% default_messages[[type]]

  # Banner icon by type
  banner_icons <- list(
    test = "exclamation-triangle-fill",
    prerelease = "info-circle-fill",
    beta = "cone-striped",
    development = "tools"
  )

  # Build banner content
  banner_content <- htmltools::tags$div(
    class = "phs-banner-content",
    # Icon
    if (!is.null(banner_icons[[type]])) {
      htmltools::tags$span(
        class = "phs-banner-icon",
        bsicons::bs_icon(banner_icons[[type]])
      )
    },
    # Message
    htmltools::tags$span(
      class = "phs-banner-message",
      banner_message
    ),
    # Dismiss button (if dismissible)
    if (dismissible) {
      htmltools::tags$button(
        class = "phs-banner-dismiss",
        type = "button",
        `aria-label` = "Dismiss banner",
        onclick = "this.parentElement.parentElement.style.display='none'",
        bsicons::bs_icon("x-lg")
      )
    }
  )

  # Build banner with type-specific class
  banner_ui <- htmltools::tags$div(
    class = paste("phs-banner", paste0("phs-banner-", type)),
    role = "alert",
    `aria-live` = "polite",
    htmltools::tags$div(
      class = "phs-banner-inner",
      banner_content
    )
  )

  # Add phs_banner class for identification
  structure(
    banner_ui,
    class = c("phs_banner", class(banner_ui))
  )
}
