#' Disconnect dependency
#'
#' @description
#' Attaches the script that takes over when the connection to the server
#' drops. It shows the banner \code{\link{phs_disconnect_ui}()} provides in
#' place of Shiny's grey overlay, and freezes the controls that need the
#' server, so a reader keeps a readable page and is told what no longer
#' works. \code{build_app_core()} attaches it once per application.
#'
#' @return An \code{htmltools::htmlDependency}.
#' @keywords internal
phs_disconnect_dependency <- function() {
  htmltools::htmlDependency(
    name = "phs-disconnect",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www/js",
    script = "phs-disconnect.js",
    all_files = FALSE
  )
}

#' The disconnect banner and its words
#'
#' @description
#' An empty alert region, and a template holding what goes into it when
#' the connection drops. The region is on the page from the start because
#' assistive technology announces an alert when content arrives in it, and
#' a region added at the moment of disconnection is not reliably
#' announced. The words sit in the page rather than in the script, so they
#' are read and changed alongside the rest of the package's text.
#'
#' The template also holds the note shown on a frozen control panel and
#' the message shown on a placeholder that can no longer load.
#'
#' @return An \code{htmltools::tagList}.
#' @keywords internal
phs_disconnect_ui <- function() {
  htmltools::tagList(
    htmltools::tags$div(
      id = "phs-disconnect-banner",
      class = "phs-disconnect-banner",
      role = "alert"
    ),
    htmltools::tags$template(
      id = "phs-disconnect-content",
      htmltools::tags$div(
        class = "phs-disconnect-banner__inner",
        htmltools::tags$p(
          class = "phs-disconnect-banner__text",
          htmltools::tags$strong(
            class = "phs-disconnect-banner__title",
            "The page has disconnected,"
          ),
          paste(
            "normal after a period of inactivity. Everything already loaded",
            "can still be read, but features like downloads will only work",
            "again once the page is reloaded."
          )
        ),
        htmltools::tags$button(
          type = "button",
          class = "btn btn-sm btn-primary phs-disconnect-banner__reload",
          "Reload page"
        )
      ),
      htmltools::tags$p(
        class = "phs-disconnect-paused",
        "Filters are paused until the page is reloaded."
      ),
      htmltools::tags$span(
        class = "phs-skeleton-unavailable",
        "Not loaded. Reload the page to see this."
      )
    )
  )
}
