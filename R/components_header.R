#' PHS page-level header renderers (internal)
#'
#' Per-page header rendering. Each page owns its own header, emitted as a
#' \code{<header>} sibling of \code{<main>} inside the page's
#' \code{bslib::nav_panel()} content.
#'
#' The home page renders the full publication header
#' (eyebrow, display H1, subtype badge, lede, meta-strip). Content pages
#' render nothing extra above \code{<main>} - each page's H1 lives inside
#' \code{<main>}.
#'
#' @keywords internal
#' @name phs_page_headers
NULL


#' Render the home-page header
#'
#' Full publication-mode header for the home page. Slots:
#' \itemize{
#'   \item \strong{eyebrow}: free-text \code{metadata$publication_info}.
#'   \item \strong{display H1}: \code{title}.
#'   \item \strong{badge}: subtype-driven (OSR badge / pill).
#'     Right and centred aligned against the H1.
#'   \item \strong{lede}: \code{subtitle}.
#'   \item \strong{meta-strip}: publication date / period covered / next
#'     update in a labelled row separated by hairlines. Sourced from
#'     \code{context$current_data_release} (resolved from
#'     \code{meta/phs-data-history.yml}) when present, falling back to
#'     \code{meta$publication_date} / \code{period_covered} /
#'     \code{next_update} per field. See \code{build_header_meta_strip}.
#' }
#'
#' @param context Build context list. Reads:
#'   \code{app_title}, \code{app_subtitle}, \code{app_meta}
#'   (with \code{publication_info}, \code{publication_date}, etc.),
#'   \code{publication_subtype}, \code{current_data_release}.
#'
#' @return An \code{htmltools} \code{<header>} tag.
#'
#' @keywords internal
phs_home_header_internal <- function(context) {
  meta <- context$app_meta %||% list()
  subtype <- context$publication_subtype

  eyebrow <- if (!is.null(meta$publication_info)) {
    htmltools::tags$div(
      class = "phs-page-header__eyebrow",
      meta$publication_info
    )
  } else {
    NULL
  }

  title_h1 <- htmltools::tags$h1(
    class = "phs-page-header__title",
    context$app_title
  )

  lede <- if (!is.null(context$app_subtitle)) {
    htmltools::tags$p(
      class = "phs-page-header__lede",
      context$app_subtitle
    )
  } else {
    NULL
  }

  meta_strip <- build_header_meta_strip(
    meta,
    current_data_release = context$current_data_release
  )

  badge <- phs_subtype_badge(subtype, meta$publication_type)

  htmltools::tags$header(
    class = "phs-page-header phs-page-header--home",
    `aria-labelledby` = "phs-home-h1",
    htmltools::tags$div(
      class = "phs-page-header__inner",
      eyebrow,
      htmltools::tags$div(
        class = "phs-page-header__title-row",
        htmltools::tags$div(
          class = "phs-page-header__text",
          htmltools::tagAppendAttributes(title_h1, id = "phs-home-h1"),
          lede
        ),
        badge
      ),
      meta_strip
    )
  )
}


#' Render a content-page header
#'
#' Compact per-page header for non-home pages. The navbar shows only the
#' PHS logo, so the app title is reinforced as a small "eyebrow" line above
#' each page's H1. The publication subtype badge (OSR badge, pill) is
#' right-aligned alongside the [eyebrow + H1 + optional subtitle] text
#' block.
#'
#' Slots:
#' \itemize{
#'   \item \strong{eyebrow}: \code{context$app_title}.
#'   \item \strong{H1}: \code{page$title} at the compact h1 size - owns
#'     the page's heading; the page emits no other H1.
#'   \item \strong{subtitle}: optional \code{page$subtitle} for short
#'     extra context below the H1 (e.g. "Quarterly admissions view").
#'   \item \strong{badge}: subtype-driven (OSR badge / pill). Hidden when
#'     no subtype and no free-text \code{publication_type}.
#' }
#'
#' @param context Build context list.
#' @param page The \code{phs_page} descriptor being materialised.
#'
#' @keywords internal
phs_page_header_internal <- function(context, page) {
  meta <- context$app_meta %||% list()
  subtype <- context$publication_subtype

  eyebrow <- if (!is.null(context$app_title)) {
    htmltools::tags$div(
      class = "phs-page-header__eyebrow",
      context$app_title
    )
  } else {
    NULL
  }

  title_h1 <- htmltools::tags$h1(
    class = "phs-page-header__title phs-page-header__title--compact",
    page$title
  )

  page_subtitle <- if (!is.null(page$subtitle) && nzchar(page$subtitle)) {
    htmltools::tags$p(
      class = "phs-page-header__subtitle",
      page$subtitle
    )
  } else {
    NULL
  }

  badge <- phs_subtype_badge(subtype, meta$publication_type)

  # The badge sits as a sibling of the [eyebrow + H1 + subtitle] text
  # block, so its vertical centre aligns to the combined text. This
  # gives the OSR badge room (80px accessibility floor) without
  # overpowering the heading.
  htmltools::tags$header(
    class = "phs-page-header phs-page-header--page",
    htmltools::tags$div(
      class = "phs-page-header__inner",
      htmltools::tags$div(
        class = "phs-page-header__title-row",
        htmltools::tags$div(
          class = "phs-page-header__text",
          eyebrow,
          title_h1,
          page_subtitle
        ),
        badge
      )
    )
  )
}


#' Render a dashboard-page header (delegates to phs_page_header_internal)
#'
#' Dashboards reuse the page-header. Using the same renderer for both
#' \code{phs_page} and \code{phs_dashboard} meaning the eyebrow, H1, and
#' subtype badge all land in identical positions when the user
#' navigates between page-mode and dashboard-mode tabs. The brand
#' identity lives at the navbar/page boundary (a gradient bar in
#' \code{_navbar.scss}).
#'
#' Kept as a named function (rather than calling
#' \code{phs_page_header_internal} directly from
#' \code{materialise.phs_dashboard}) so future divergence - for example,
#' to support a dashboard-specific summary slot - has an obvious extension
#' point without touching the materialise method.
#'
#' @param context Build context. Reads \code{app_title} (eyebrow) and
#'   \code{publication_subtype} (subtype badge dispatch).
#' @param page The materialised dashboard descriptor. Reads \code{title}
#'   and \code{subtitle}.
#'
#' @keywords internal
phs_dashboard_header_internal <- function(context, page) {
  phs_page_header_internal(context, page)
}


# ------------------------------------------------------------------------------
# Subtype badge dispatch
# ------------------------------------------------------------------------------

#' Render the publication-subtype badge
#'
#' Dispatches on \code{metadata$publication_subtype} (set by the subtype
#' wrappers \code{phs_accredited_official_stats}, \code{phs_official_stats},
#' \code{phs_official_stats_in_dev}). Falls back to a generic text pill
#' when no subtype is set but a free-text \code{publication_type} is
#' supplied via \code{phs_publication()}.
#'
#' @param subtype Character or NULL. The machine-readable subtype slug.
#' @param publication_type Character or NULL. Display label.
#'
#' @return An \code{htmltools} tag, or NULL.
#'
#' @keywords internal
phs_subtype_badge <- function(subtype, publication_type = NULL) {
  if (identical(subtype, "accredited_official_stats")) {
    return(htmltools::tags$div(
      class = "phs-page-header__badge phs-page-header__badge--osr",
      role = "img",
      `aria-label` = "Accredited official statistics",
      htmltools::HTML(osr_aos_svg())
    ))
  }
  if (identical(subtype, "official_stats")) {
    return(htmltools::tags$div(
      class = "phs-page-header__badge phs-page-header__badge--pill",
      "Official statistics"
    ))
  }
  if (identical(subtype, "official_stats_in_dev")) {
    return(htmltools::tags$div(
      class = "phs-page-header__badge phs-page-header__badge--in-dev",
      "Official statistics in development"
    ))
  }
  if (!is.null(publication_type)) {
    return(htmltools::tags$div(
      class = "phs-page-header__badge phs-page-header__badge--pill",
      publication_type
    ))
  }
  NULL
}


# ------------------------------------------------------------------------------
# Meta-strip helpers
# ------------------------------------------------------------------------------

#' Build the home-header meta-strip
#'
#' @description
#' Renders the labelled row of publication date / period covered / next
#' update. Each entry is hidden when its value is empty so the strip
#' degrades gracefully when only some fields are supplied.
#'
#' Resolution order, per field:
#' \enumerate{
#'   \item \code{current_data_release} (resolved from
#'         \code{meta/phs-data-history.yml} - the latest entry whose
#'         date is on-or-before today; see
#'         \code{resolve_current_data_release}).
#'   \item \code{meta} (the descriptor's \code{metadata} list).
#' }
#'
#' The state-file value wins when both are present so consumers can
#' commit a YAML refresh without touching the descriptor's metadata
#' on every release. Apps that have no state file fall back to the
#' \code{metadata$publication_date} / \code{period_covered} /
#' \code{next_update} fields.
#'
#' Field mapping (state-file -> meta):
#' \tabular{ll}{
#'   \code{current_data_release$date}           \tab \code{meta$publication_date} \cr
#'   \code{current_data_release$period_covered} \tab \code{meta$period_covered}   \cr
#'   \code{current_data_release$next_update}    \tab \code{meta$next_update}      \cr
#' }
#'
#' @param meta Named list. App-level metadata (typically
#'   \code{context$app_meta}).
#' @param current_data_release Named list or \code{NULL}. The current
#'   data-release entry, typically \code{context$current_data_release}.
#'
#' @keywords internal
build_header_meta_strip <- function(meta, current_data_release = NULL) {
  current_data_release <- current_data_release %||% list()

  # Per-field resolution: state-file value wins, metadata is fallback.
  # `coalesce_field()` keeps the resolution rule in one place so adding
  # a new field is a single edit (and the future "data quality"
  # surfacing reuses the same idea).
  coalesce_field <- function(state_field, meta_field) {
    state_val <- current_data_release[[state_field]]
    if (!is.null(state_val) && nzchar(as.character(state_val))) {
      return(as.character(state_val))
    }
    meta_val <- meta[[meta_field]]
    if (!is.null(meta_val) && nzchar(as.character(meta_val))) {
      return(as.character(meta_val))
    }
    NULL
  }

  entries <- list(
    list(
      label = "Publication date:",
      value = format_publication_date(
        coalesce_field("date", "publication_date")
      )
    ),
    list(
      label = "Period covered:",
      value = coalesce_field("period_covered", "period_covered")
    ),
    list(
      label = "Next update:",
      value = format_publication_date(
        coalesce_field("next_update", "next_update")
      )
    )
  )
  entries <- Filter(function(e) !is.null(e$value) && nzchar(e$value), entries)
  if (length(entries) == 0) {
    return(NULL)
  }

  htmltools::tags$div(
    class = "phs-page-header__meta",
    lapply(entries, function(e) {
      htmltools::tags$span(
        class = "phs-page-header__meta-item",
        htmltools::tags$span(class = "phs-page-header__meta-label", e$label),
        " ",
        htmltools::tags$span(class = "phs-page-header__meta-value", e$value)
      )
    })
  )
}


#' Format Publication Date
#' @keywords internal
format_publication_date <- function(date_string) {
  if (is.null(date_string) || !nzchar(date_string)) {
    return(NULL)
  }
  tryCatch(
    {
      date_obj <- as.Date(date_string)
      format(date_obj, "%d %B %Y") # e.g. "15 June 2024"
    },
    error = function(e) {
      date_string # Return as-is if parsing fails
    }
  )
}


#' Read and cache the bundled OSR accredited official statistics badge
#'
#' Reads the SVG file once on first call and memoises the result. Inlining
#' the SVG directly into the header markup avoids any dependency on a
#' Shiny resource path resolving correctly at runtime, lets the icon be
#' styled via CSS (currentColor, sizing) and keeps the page request count
#' down by one. The SVG ships with the package at
#' \code{inst/www/img/osr-aos-logo.svg}.
#'
#' @keywords internal
osr_aos_svg <- local({
  cached <- NULL
  function() {
    if (is.null(cached)) {
      path <- system.file("www", "img", "osr-aos-logo.svg",
        package = "phsshiny"
      )
      if (!nzchar(path)) {
        warning(
          "OSR Accredited official statistics SVG not found in package; ",
          "the accredited subtype label will render without the badge",
          call. = FALSE
        )
        cached <<- ""
      } else {
        cached <<- paste(readLines(path, warn = FALSE), collapse = "")
      }
    }
    cached
  }
})
