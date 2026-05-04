#' Auto-generated About Pages
#'
#' @description
#' Internal functions that generate about page descriptors (about the app,
#' about the data, about the statistics) from application metadata.
#' These are injected into app templates automatically and placed in the
#' "About" navbar dropdown alongside compliance pages.
#'
#' @name about-pages
#' @keywords internal
NULL


#' Generate an "About this app" page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing information about the
#' application: description, purpose, and contact details. Content is
#' driven by metadata fields.
#'
#' @param config List or \code{NULL}. App configuration.
#' @param metadata Named list. App metadata. Uses \code{description} and
#'   \code{contact} fields.
#'
#' @return A \code{phs_page} descriptor with \code{id = "about"}, or
#'   \code{NULL} if insufficient metadata.
#'
#' @keywords internal
about_app_page <- function(config = NULL, metadata = list()) {
  app_title <- metadata$title %||% "this application"
  description <- metadata$description
  contact <- metadata$contact

  # Need at least a description or contact info to generate a page
  if (is.null(description) && is.null(contact)) {
    return(NULL)
  }

  fallback_parts <- character(0)
  if (!is.null(description)) {
    fallback_parts <- c(fallback_parts, paste0(description, "\n"))
  }
  if (!is.null(contact)) {
    fallback_parts <- c(fallback_parts, "## Contact\n")
    if (!is.null(contact$name)) {
      fallback_parts <- c(fallback_parts, paste0("**Team:** ", contact$name, "\n"))
    }
    if (!is.null(contact$email)) {
      fallback_parts <- c(
        fallback_parts,
        paste0(
          "**Email:** [", contact$email, "](mailto:", contact$email, ")\n"
        )
      )
    }
  }
  fallback_body <- paste(fallback_parts, collapse = "\n")

  parsed <- load_compliance_template(
    path = system.file("templates", "about-app.md", package = "phsshiny"),
    substitutions = list(
      app_title = app_title,
      app_description = description %||% "No description provided.",
      contact_name = contact$name %||% "",
      contact_email = contact$email %||% ""
    ),
    fallback_title = paste("About", app_title),
    fallback_body = fallback_body
  )

  phs_page(
    parsed$title,
    phs_text(parsed$body),
    icon = "info-circle",
    id = PAGE_ID_ABOUT
  )
}


#' Generate an "About the data" page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing information about
#' data sources, update schedules, and table-level metadata.
#'
#' @param pages List of \code{phs_page} or \code{phs_topic} descriptors
#'   from the application (used to extract table metadata).
#' @param metadata Named list. App-level metadata. Uses
#'   \code{data_sources}, \code{data_updated}, and
#'   \code{update_frequency} fields.
#'
#' @return A \code{phs_page} descriptor with \code{id = "about-data"}, or
#'   \code{NULL} if no data information exists.
#'
#' @keywords internal
about_data_page <- function(pages = list(), metadata = list()) {
  app_title <- metadata$title %||% "this application"
  data_sources <- metadata$data_sources
  data_updated <- metadata$data_updated
  update_frequency <- metadata$update_frequency

  # Extract table-level metadata
  table_metas <- extract_table_metadata(pages)

  # Need at least some data info to generate a page
  if (is.null(data_sources) && is.null(data_updated) &&
      is.null(update_frequency) && length(table_metas) == 0) {
    return(NULL)
  }

  sections <- list()

  # Data sources section
  if (!is.null(data_sources)) {
    sources_md <- paste0(
      "The data in this application comes from the following sources:\n\n",
      paste("-", data_sources, collapse = "\n")
    )
    sections <- c(sections, list(
      phs_section("Data Sources", phs_text(sources_md))
    ))
  }

  # Update information section
  update_parts <- character(0)
  if (!is.null(data_updated)) {
    update_parts <- c(
      update_parts,
      paste0("- **Last updated:** ", data_updated)
    )
  }
  if (!is.null(update_frequency)) {
    update_parts <- c(
      update_parts,
      paste0("- **Update frequency:** ", update_frequency)
    )
  }
  if (length(update_parts) > 0) {
    sections <- c(sections, list(
      phs_section("Updates",
        phs_text(paste(update_parts, collapse = "\n"))
      )
    ))
  }

  # Table metadata sections
  for (tm in table_metas) {
    table_name <- tm$caption %||% "Data Table"
    meta_md <- format_table_metadata(tm)
    sections <- c(sections, list(
      phs_section(table_name, phs_text(meta_md))
    ))
  }

  do.call(
    phs_page,
    c(
      list(title = "About the data", icon = "database", id = PAGE_ID_DATA),
      sections
    )
  )
}


#' Generate an "About the statistics" page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing information about
#' the statistical methodology used in the publication.
#'
#' @param metadata Named list. App-level metadata. Uses
#'   \code{statistics_description} field.
#'
#' @return A \code{phs_page} descriptor with \code{id = "statistics"},
#'   or \code{NULL} if no statistics description exists.
#'
#' @keywords internal
about_statistics_page <- function(metadata = list()) {
  app_title <- metadata$title %||% "this application"
  stats_desc <- metadata$statistics_description

  if (is.null(stats_desc)) {
    return(NULL)
  }

  fallback_body <- paste0(
    "## Statistical methods\n\n",
    stats_desc
  )

  parsed <- load_compliance_template(
    path = system.file("templates", "about-statistics.md", package = "phsshiny"),
    substitutions = list(
      app_title = app_title,
      statistics_description = stats_desc
    ),
    fallback_title = "About the statistics",
    fallback_body = fallback_body
  )

  phs_page(
    parsed$title,
    phs_text(parsed$body),
    icon = "calculator",
    id = PAGE_ID_STATISTICS
  )
}
