#' Create a general PHS application
#'
#' @description
#' The primary entry point for building PHS Shiny applications. Creates a
#' complete, standardised application from content descriptors. Application
#' developers provide content, the framework handles all Shiny UI, server
#' code, navigation, compliance pages, and styling.
#'
#' @param type Character. Application type. Currently supported:
#'   \code{"publication"} (default), \code{"data_explorer"}.
#' @param title Character. Application title (shown in the navbar and
#'   browser tab).
#' @param subtitle Character or \code{NULL}. Subtitle shown after the
#'   title (e.g., \code{"Annual publication"}).
#' @param home_page A \code{\link{phs_page}()} or
#'   \code{\link{phs_home_page}()} descriptor for the landing page.
#'   Required for publications; optional for data explorers.
#' @param pages List of \code{\link{phs_page}()} or
#'   \code{\link{phs_topic}()} descriptors. The content pages of the
#'   application. About and compliance pages (accessibility, privacy,
#'   data, statistics) are added automatically.
#' @param metadata Named list. Publication metadata used for about pages,
#'   compliance pages, and the footer. Expected keys:
#'   \describe{
#'     \item{description}{Character. Description of the publication.}
#'     \item{contact}{List with \code{name} and/or \code{email}.}
#'     \item{publication_date}{Character. Publication date (e.g.
#'       "2024-06-15"). Shown in the home-page header when no
#'       \code{phs-data-history.yml} state file is present.}
#'     \item{publication_type}{Character. Type of publication (e.g.
#'       "Annual report", "Statistical release"). Shown in the header.
#'       Fixed automatically by the official-statistics subtypes, see
#'       \code{\link{phs_official_stats}()}.}
#'     \item{publication_info}{Character. Short free-text line shown above
#'       the title on the home-page header.}
#'     \item{period_covered}{Character. Reporting period shown in the
#'       home-page meta strip when no data-history state file is present.}
#'     \item{next_update}{Character. Next update date.}
#'     \item{data_sources}{Character vector. Data source names.}
#'     \item{data_updated}{Character. When data was last updated.}
#'     \item{update_frequency}{Character. How often data is updated.}
#'     \item{statistics_description}{Character. Statistical methodology.}
#'     \item{version}{Character. Application version shown in the footer.}
#'     \item{publication_subtype}{Character. Machine-readable subtype key,
#'       set automatically by the official-statistics subtypes. Drives the
#'       accreditation badge or pill. Not normally set by hand.}
#'   }
#'   All keys are optional. Pages and footer elements that have no metadata
#'   to show are omitted rather than rendered empty.
#' @param config List, character, or \code{NULL}. Settings that override
#'   the package defaults, as a named list or the path to a YAML file that
#'   holds its settings under a \code{default} section. See
#'   \code{vignette("configuration")} for every setting and what it does.
#' @param theme_mode Logical. Enable the light/dark/auto theme toggle.
#'   Default: \code{TRUE}.
#' @param global_controls A \code{list()} of filter and switch descriptors
#'   (\code{\link{phs_filter_select}}, \code{\link{phs_filter_range}}, etc.),
#'   or \code{NULL}. Global filters apply to every component on every page that
#'   includes a \code{\link{phs_control_panel}()} (unless the panel sets
#'   \code{global_controls = FALSE} or a component opts out with
#'   \code{filters = NULL}). Global filter values persist across page navigation.
#'   Default: \code{NULL}.
#' @param banner A \code{\link{phs_banner}()} object or \code{NULL}.
#'   Optional application-wide banner displayed between navbar and header
#'   for notifying users about app status (test, beta, prerelease, etc.).
#'   Default: \code{NULL} (no banner).
#' @param ... Additional arguments reserved for future app types.
#'
#' @return A Shiny app object (\code{shiny::shinyApp}).
#'
#' @examples
#' \dontrun{
#' app <- phs_app(
#'   type = "publication",
#'   title = "Cancer Incidence in Scotland",
#'   subtitle = "Annual publication",
#'   home_page = phs_home_page(
#'     phs_section(
#'       "Overview",
#'       phs_text("Cancer incidence summary for Scotland.")
#'     )
#'   ),
#'   pages = list(
#'     phs_page(
#'       "Trends",
#'       phs_section(
#'         "Key Findings",
#'         phs_kpi(title = "New cases", value = 35000, trend = "+2.1%"),
#'         phs_text("Incidence has risen slightly.")
#'       )
#'     )
#'   ),
#'   metadata = list(
#'     contact = list(name = "Cancer Team", email = "phs.cancer@phs.scot")
#'   )
#' )
#'
#' shiny::runApp(app)
#' }
#'
#' @seealso \code{\link{phs_publication}()}, \code{\link{phs_home_page}()},
#'   \code{\link{phs_page}()}, \code{\link{phs_topic}()},
#'   \code{\link{phs_section}()}, \code{\link{phs_kpi}()},
#'   \code{\link{phs_table}()}, \code{\link{phs_chart}()},
#'   \code{\link{phs_text}()}
#'
#' @family app-builders
#' @export
phs_app <- function(type = "publication", title, subtitle = NULL,
                    home_page = NULL, pages = list(),
                    global_controls = NULL,
                    metadata = list(), config = NULL,
                    theme_mode = TRUE, banner = NULL, ...) {
  # Validate inputs
  validate_choice(
    type, "type",
    c("publication", "data_explorer")
  )
  validate_string(title, "title")
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_logical(theme_mode, "theme_mode")

  # Validate global_controls: must be a list of filter/switch descriptors
  if (!is.null(global_controls)) {
    assert_that(
      is.list(global_controls),
      "global_controls must be a list of filter/switch descriptors or NULL."
    )
    for (i in seq_along(global_controls)) {
      assert_that(
        inherits(global_controls[[i]], "phs_filter") ||
          inherits(global_controls[[i]], "phs_switch"),
        sprintf(
          paste0(
            "global_controls item %d must be a filter or switch descriptor ",
            "(phs_filter_select(), phs_filter_range(), etc.), not '%s'."
          ),
          i, paste(class(global_controls[[i]]), collapse = "/")
        )
      )
      # Optional filters are toggled on or off through a page's own
      # "Edit filters" menu. The sidebar group global filters render into
      # has no such menu, so an optional filter declared here would show
      # with no way to add or remove it.
      assert_that(
        !isTRUE(global_controls[[i]]$optional),
        sprintf(
          paste0(
            "global_controls item %d is optional, which is available on a ",
            "page control panel only. Move it to phs_page(controls = )."
          ),
          i
        )
      )
    }
  }

  # Validate banner (must be phs_banner object or NULL)
  if (!is.null(banner) && !inherits(banner, "phs_banner")) {
    stop("banner must be created with phs_banner() or NULL", call. = FALSE)
  }

  # Home page validation
  if (type == "publication") {
    assert_that(
      !is.null(home_page),
      "Publications require a home_page. Use phs_home_page() or phs_page()."
    )
  }
  if (type == "data_explorer") {
    # Data explorers are dashboard-style apps - the home page chrome is
    # publication-specific and rejected up front.
    assert_that(
      is.null(home_page),
      paste0(
        "phs_data_explorer() does not accept a home_page. ",
        "Use phs_publication() if you need a home page."
      )
    )
  }
  if (!is.null(home_page)) {
    # Home page publication-specific chrome (eyebrow, type badge, meta-strip)
    assert_that(
      inherits(home_page, "phs_page"),
      "home_page must be a phs_page() or phs_home_page() descriptor."
    )
  }

  # Validate pages list items
  for (i in seq_along(pages)) {
    assert_that(
      inherits(pages[[i]], "phs_page") ||
        inherits(pages[[i]], "phs_topic") ||
        inherits(pages[[i]], "phs_dashboard"),
      sprintf(
        paste0(
          "Item %d in 'pages' must be phs_page(), phs_topic() or ",
          "phs_dashboard(), not '%s'."
        ),
        i, paste(class(pages[[i]]), collapse = "/")
      )
    )
  }

  # Load configuration
  app_config <- phs_config(config = config)

  # Store title in metadata for compliance pages
  metadata$title <- metadata$title %||% title

  # Dispatch to the appropriate builder

  switch(type,
    "publication" = build_publication_app(
      title = title,
      subtitle = subtitle,
      home_page = home_page,
      pages = pages,
      global_controls = global_controls,
      metadata = metadata,
      config = app_config,
      theme_mode = theme_mode,
      banner = banner,
      ...
    ),
    "data_explorer" = build_data_explorer_app(
      title = title,
      subtitle = subtitle,
      home_page = home_page,
      pages = pages,
      global_controls = global_controls,
      metadata = metadata,
      config = app_config,
      theme_mode = theme_mode,
      banner = banner,
      ...
    ),
    stop(
      "App type '", type, "' is not yet implemented.",
      call. = FALSE
    )
  )
}


#' Create a PHS application for a publication
#'
#' @description
#' Convenience wrapper for \code{phs_app(type = "publication", ...)}.
#' Creates a standardised statistical publication with tabbed navigation,
#' about and compliance pages, and consistent PHS branding. A
#' \code{home_page} is required. Filters and control panels are available
#' exactly as they are for every other app type.
#'
#' @inheritParams phs_app
#'
#' @return A Shiny app object (\code{shiny::shinyApp}).
#' @family app-builders
#'
#' @examples
#' \dontrun{
#' app <- phs_publication(
#'   title = "Hospital Activity Statistics",
#'   home_page = phs_home_page(
#'     phs_section(
#'       "Summary",
#'       phs_kpi(title = "Admissions", value = 250000),
#'       phs_text("Hospital activity has remained stable.")
#'     )
#'   ),
#'   pages = list(
#'     phs_page(
#'       "Data",
#'       phs_section(
#'         "Full Data",
#'         phs_table(my_data, caption = "Table 1: Hospital Activity")
#'       )
#'     )
#'   ),
#'   metadata = list(
#'     contact = list(email = "phs.hospital@phs.scot"),
#'     publication_date = "2024-06-01"
#'   )
#' )
#'
#' shiny::runApp(app)
#' }
#'
#' @seealso \code{\link{phs_app}()}, \code{\link{phs_data_explorer}()},
#'   \code{\link{phs_home_page}()}
#'
#' @export
phs_publication <- function(title, subtitle = NULL,
                            home_page, pages = list(),
                            global_controls = NULL,
                            metadata = list(), config = NULL,
                            theme_mode = TRUE, banner = NULL, ...) {
  phs_app(
    type = "publication",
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
