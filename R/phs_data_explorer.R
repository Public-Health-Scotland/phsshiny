#' Create a PHS data explorer application
#'
#' @description
#' Convenience wrapper for \code{phs_app(type = "data_explorer", ...)}.
#' Creates a standardised data explorer application with tabbed navigation,
#' compliance pages, and consistent PHS branding.
#'
#' The data explorer type is intentionally minimal at this stage. It
#' behaves like \code{\link{phs_publication}()} but makes \code{home_page}
#' optional and omits the publication-specific home-page header chrome.
#' Filters and control panels work identically across all app types.
#'
#' Data explorer apps typically include page-level filters via
#' \code{\link{phs_control_panel}()} with \code{\link{phs_filter_select}()},
#' \code{\link{phs_filter_range}()}, etc. Filters are defined per page and
#' automatically bind to data components (tables, charts, KPIs).
#'
#' @inheritParams phs_app
#'
#' @return A Shiny app object (\code{shiny::shinyApp}).
#' @family app-builders
#'
#' @examples
#' \dontrun{
#' # Sample data
#' hospital_data <- data.frame(
#'   Board = rep(c("NHS Lothian", "NHS GGC"), each = 4),
#'   Year = rep(2021:2024, 2),
#'   Admissions = c(1200, 1300, 1250, 1400, 2100, 2200, 2150, 2300)
#' )
#'
#' app <- phs_data_explorer(
#'   title = "Hospital Activity Explorer",
#'   pages = list(
#'     phs_page("Summary",
#'       controls = phs_control_panel(
#'         phs_filter_select("board",
#'           column = "Board",
#'           label = "NHS Board",
#'           choices = c("NHS Lothian", "NHS GGC")
#'         ),
#'         phs_filter_range("year",
#'           column = "Year",
#'           label = "Year", min = 2021, max = 2024
#'         )
#'       ),
#'       phs_section("Key Metrics",
#'         layout = "columns",
#'         phs_kpi(
#'           title = "Admissions", data = hospital_data,
#'           column = "Admissions", calc = "sum"
#'         ),
#'         phs_kpi(
#'           title = "National Total", data = hospital_data,
#'           column = "Admissions", calc = "sum", filters = NULL
#'         )
#'       ),
#'       phs_section(
#'         "Activity Data",
#'         phs_table(hospital_data, caption = "Hospital Activity")
#'       )
#'     )
#'   ),
#'   metadata = list(
#'     contact = list(email = "phs.hospital@phs.scot")
#'   )
#' )
#'
#' shiny::runApp(app)
#' }
#'
#' @seealso \code{\link{phs_app}()}, \code{\link{phs_publication}()},
#'   \code{\link{phs_control_panel}()}, \code{\link{phs_filter_select}()}
#'
#' @export
phs_data_explorer <- function(title, subtitle = NULL,
                              home_page = NULL, pages = list(),
                              global_controls = NULL,
                              metadata = list(),
                              config = NULL, theme_mode = TRUE,
                              banner = NULL, ...) {
  validate_string(title, "title")
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_list(metadata, "metadata")
  validate_logical(theme_mode, "theme_mode")

  phs_app(
    type = "data_explorer",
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
