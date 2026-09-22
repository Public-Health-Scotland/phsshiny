# The faces an application uses are carried by the package rather than
# fetched while a page is built. A health service server may have no
# route to a font host, and a fetch at build time fails the whole
# application rather than the typeface, so the reader gets an error page
# instead of an unstyled one.

# The fallbacks after each packaged face, so a browser that will not take
# the file still has something to set the page in.
.phs_font_fallbacks <- c(
  "-apple-system", "BlinkMacSystemFont", "Segoe UI", "Roboto",
  "Helvetica Neue", "Arial", "sans-serif"
)

.phs_mono_fallbacks <- c(
  "SFMono-Regular", "Menlo", "Consolas", "Liberation Mono", "monospace"
)

# The stylesheet declaring the packaged faces, at the path .onLoad()
# registers inst/www under. The font files sit beside it and are named
# relatively from inside it, so they resolve against the same prefix.
.phs_font_stylesheet_href <- "phsshiny/fonts/phs-fonts.css"

#' The family and its fallbacks, as a font collection
#'
#' @description
#' A \code{bslib::font_collection()} naming the packaged family first and
#' its fallbacks after it. The family is wrapped in a
#' \code{bslib::font_link()} pointing at the stylesheet the package
#' serves, so the collection carries the faces with it. A theme built from
#' it delivers the typeface wherever it is used, including a bare
#' \code{shiny::fluidPage(theme = phs_theme())} that never goes through
#' \code{\link{phs_app}()}.
#'
#' @param name Character. The packaged family, such as
#'   \code{"Source Sans 3"}.
#' @return A \code{bslib::font_collection} object.
#' @keywords internal
phs_font_collection <- function(name) {
  fallbacks <- if (grepl("mono|code", name, ignore.case = TRUE)) {
    .phs_mono_fallbacks
  } else {
    .phs_font_fallbacks
  }

  do.call(
    bslib::font_collection,
    c(
      list(bslib::font_link(name, href = .phs_font_stylesheet_href)),
      as.list(fallbacks)
    )
  )
}
