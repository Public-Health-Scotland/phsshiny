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


# =============================================================================
# History-section helpers (shared by about_app_page / about_data_page)
# =============================================================================
# State-file histories (release history, data update history) render as
# a `phs_section()` containing a `phs_table()` with the standard PHS
# chrome (paginated, downloadable, no search by default). The table
# reuses the framework's table styling for consistency with the rest of
# the app, and inherits the existing CSV download handler so
# governance reviewers can pull a copy without copy-pasting.
#
# The display configuration for each schema's table sits next to the
# helpers so the mapping from YAML field to column header is one
# obvious site to edit. Adding a new history file (e.g.
# data-quality.yml) means adding one entry here plus calling
# `build_history_section()` from the relevant about page.

# Display configuration: name -> list(title, columns, intro).
#   columns: named list mapping field name -> display label.
#   intro:   one-sentence prose introducing the table (rendered as a
#            phs_text() above the phs_table()).
#   title:   the section heading used in the about page.
#
# A history with no entries skips the section entirely (see
# build_history_section). Keeping the config separate from the
# constructor makes it trivial to localise / theme later.
.history_display_configs <- list(
  app_history = list(
    title = "Release history",
    intro = paste(
      "Code releases for this app, newest first. Each entry records a",
      "version, release date, and an optional one-line note.",
      "Edit `meta/phs-app-history.yml` (via",
      "`phsshiny::phs_create_app_release()`) to update."
    ),
    columns = list(
      version = "Version",
      date    = "Date",
      notes   = "Notes"
    )
  ),
  data_history = list(
    title = "Data update history",
    intro = paste(
      "Data refreshes for this publication, newest first. Each entry",
      "records the refresh date, period the data covers, the planned",
      "next update, the source identifiers, and an optional note.",
      "Edit `meta/phs-data-history.yml` (via",
      "`phsshiny::phs_create_data_release()`) to update."
    ),
    columns = list(
      date           = "Date",
      period_covered = "Period covered",
      next_update    = "Next update",
      sources        = "Sources",
      notes          = "Notes"
    )
  )
)


#' Convert a list of state-file entries into a display data frame
#'
#' @description
#' Pure helper. Maps each entry's fields onto the columns named in
#' \code{columns}, with two normalisations: missing fields become
#' \code{NA_character_} (so the data frame has a consistent shape) and
#' vector-valued fields (e.g. \code{sources}) join with "; " for human
#' display. The result is a data frame in the same row order as
#' \code{entries} (which the framework already sorts newest-first).
#'
#' @param entries List of state-file entries (e.g. from
#'   \code{phs_read_app_history()}).
#' @param columns Named list. Names are field names in \code{entries};
#'   values are display labels for the resulting data frame.
#'
#' @return A data frame with one row per entry. Empty entries argument
#'   returns a 0-row data frame with the right columns so downstream
#'   `phs_table()` callers don't need to special-case empty.
#'
#' @keywords internal
history_entries_to_df <- function(entries, columns) {
  field_names <- names(columns)
  display_labels <- unlist(columns, use.names = FALSE)

  if (length(entries) == 0L) {
    df <- as.data.frame(
      stats::setNames(
        replicate(length(field_names), character(0), simplify = FALSE),
        display_labels
      ),
      stringsAsFactors = FALSE,
      check.names = FALSE
    )
    return(df)
  }

  rows <- lapply(entries, function(entry) {
    vapply(field_names, function(field) {
      val <- entry[[field]]
      # Missing / empty optional fields render as an empty string. We
      # could keep NA_character_ here for "true missing" semantics, but
      # DT renders NA as the literal string "NA" by default which looks
      # unprofessional in the about pages. Empty string is the standard
      # CSV / display convention for "this field doesn't apply" and
      # round-trips through download -> re-parse to NA via read.csv's
      # default na.strings = "NA" (so consumers re-parsing the CSV
      # don't accidentally read "" as a literal value).
      if (is.null(val) || length(val) == 0L) {
        return("")
      }
      # Vector-valued fields (sources) flatten with "; ". Single values
      # convert via as.character (Date -> ISO-8601, numeric -> string).
      if (length(val) > 1L) {
        return(paste(unlist(val), collapse = "; "))
      }
      as.character(val)
    }, character(1))
  })

  df <- do.call(rbind, lapply(rows, function(r) {
    as.data.frame(as.list(r), stringsAsFactors = FALSE, check.names = FALSE)
  }))
  stats::setNames(df, display_labels)
}


#' Build a history-table section for an about page
#'
#' @description
#' Returns a \code{phs_section()} containing the table when the history
#' is non-empty; returns \code{NULL} otherwise so callers can drop it
#' from the section list with a single \code{Filter(Negate(is.null), ...)}.
#'
#' @param schema_name Character. Schema key (\code{"app_history"} or
#'   \code{"data_history"}). Used to look up the display config in
#'   \code{.history_display_configs}.
#' @param entries List of state-file entries.
#'
#' @return A \code{phs_section} descriptor, or \code{NULL}.
#' @keywords internal
build_history_section <- function(schema_name, entries) {
  if (length(entries) == 0L) {
    return(NULL)
  }

  cfg <- .history_display_configs[[schema_name]]
  if (is.null(cfg)) {
    stop(
      sprintf("Unknown history display config: '%s'", schema_name),
      call. = FALSE
    )
  }

  df <- history_entries_to_df(entries, cfg$columns)

  phs_section(
    cfg$title,
    phs_text(cfg$intro),
    phs_table(
      df,
      caption     = cfg$title,
      page_length = 10L,
      searchable  = FALSE,
      download    = TRUE,
      filters     = NULL # history tables don't participate in page filters
    )
  )
}


#' Generate an "About this app" page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing information about the
#' application: description, purpose, contact details, and (when
#' supplied) a release-history table sourced from
#' \code{meta/phs-app-history.yml}.
#'
#' Either prose-from-metadata OR a non-empty release history is enough
#' to produce the page - apps that only commit \code{phs-app-history.yml}
#' but no \code{description} / \code{contact} still get an about-app
#' page populated from the file.
#'
#' @param config List or \code{NULL}. App configuration.
#' @param metadata Named list. App metadata. Uses \code{description} and
#'   \code{contact} fields.
#' @param app_release_history List. Output of \code{phs_read_app_history()}.
#'   Newest first. Default \code{list()} (no history).
#'
#' @return A \code{phs_page} descriptor with \code{id = "about"}, or
#'   \code{NULL} if neither prose metadata nor history exists.
#'
#' @keywords internal
about_app_page <- function(config = NULL, metadata = list(),
                           app_release_history = list()) {
  app_title <- metadata$title %||% "this application"
  description <- metadata$description
  contact <- metadata$contact
  has_history <- length(app_release_history) > 0L

  # Need at least description, contact info, or release history to
  # justify rendering the page. The page is otherwise empty.
  if (is.null(description) && is.null(contact) && !has_history) {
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

  # Section list: prose body always first; release-history table
  # appears after when meta/phs-app-history.yml is non-empty.
  sections <- list(phs_text(parsed$body))
  history_section <- build_history_section("app_history", app_release_history)
  if (!is.null(history_section)) sections <- c(sections, list(history_section))

  do.call(
    phs_page,
    c(
      list(title = parsed$title, icon = "info-circle", id = PAGE_ID_ABOUT),
      sections
    )
  )
}


#' Generate an "About the data" page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing information about
#' data sources, update schedules, and table-level metadata. When
#' \code{data_release_history} is non-empty, an "Update history" table
#' sourced from \code{meta/phs-data-history.yml} is appended.
#'
#' A non-empty data-release history is enough to produce the page on its
#' own - apps that only commit \code{phs-data-history.yml} but no
#' \code{metadata$data_sources} / \code{data_updated} fields still get
#' an about-data page populated from the file.
#'
#' @param pages List of \code{phs_page} or \code{phs_topic} descriptors
#'   from the application (used to extract table metadata).
#' @param metadata Named list. App-level metadata. Uses
#'   \code{data_sources}, \code{data_updated}, and
#'   \code{update_frequency} fields.
#' @param data_release_history List. Output of
#'   \code{phs_read_data_history()}. Newest first. Default \code{list()}.
#'
#' @return A \code{phs_page} descriptor with \code{id = "about-data"}, or
#'   \code{NULL} if no data information exists.
#'
#' @keywords internal
about_data_page <- function(pages = list(), metadata = list(),
                            data_release_history = list()) {
  app_title <- metadata$title %||% "this application"
  data_sources <- metadata$data_sources
  data_updated <- metadata$data_updated
  update_frequency <- metadata$update_frequency
  has_history <- length(data_release_history) > 0L

  # Extract table-level metadata
  table_metas <- extract_table_metadata(pages)

  # Need at least some data info OR a non-empty data-release history to
  # justify rendering the page. The about-data page would otherwise be
  # an empty container.
  if (is.null(data_sources) && is.null(data_updated) && 
    is.null(update_frequency) && length(table_metas) == 0 &&
    !has_history) {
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
      phs_section(
        "Updates",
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

  # Update-history section (newest-first table from phs-data-history.yml).
  # Appended last so the prose / source / table-metadata material stays at
  # the top of the page.
  history_section <- build_history_section("data_history", data_release_history)
  if (!is.null(history_section)) sections <- c(sections, list(history_section))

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
