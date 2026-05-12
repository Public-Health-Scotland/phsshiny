# Page-level Table of Contents (TOC) sidebar
#
# Opt-in per-page via `phs_page(toc = TRUE)`. Renders a sticky right-
# column nav listing the page's top-level `phs_section` headings.
# Anchor links scroll to the matching section; an IntersectionObserver
# in phs-toc.js highlights the active entry as the user scrolls.
#
# Scope: top-level sections only (i.e. direct children of phs_page).
# Nested sections (H3s) within a section are excluded. Future expansion
# (configurable depth, H3 inclusion) is to be determined.


#' Build the page-level TOC sidebar
#'
#' @description
#' Collects top-level \code{phs_section} children from a \code{phs_page}
#' descriptor, generates stable, unique anchor IDs, and returns an
#' \code{<aside>} containing a \code{<nav>} of anchor links.
#'
#' The returned object is a list with two components:
#' \describe{
#'   \item{\code{aside}}{The \code{<aside>} tag, or \code{NULL} if the
#'     page has no titled top-level sections.}
#'   \item{\code{section_ids}}{Named character vector mapping each
#'     section's positional index (\code{"1"}, \code{"2"}, ...) to the
#'     generated anchor ID. The caller injects these IDs onto the
#'     materialised section UIs so the in-page anchor targets match the
#'     TOC links.}
#' }
#'
#' Splitting "build IDs" from "render aside" lets the page materialiser
#' apply IDs to sections without re-walking the descriptor tree.
#'
#' @param page A \code{phs_page} descriptor (the un-materialised one - we
#'   only need access to \code{page$children} and each child's title).
#' @param page_id Page identifier used to derive deterministic IDs for
#'   the disclosure toggle and nav. Defaults to \code{page$id}; the
#'   parameter is exposed so the materialiser can pass the resolved
#'   page id when descriptors omit one.
#'
#' @return A list with \code{aside} and \code{section_ids}.
#' @keywords internal
build_toc_from_page <- function(page, page_id = page$id) {
  # Collect (index, title) for each TITLED top-level section.
  entries <- list()
  for (i in seq_along(page$children)) {
    child <- page$children[[i]]
    if (inherits(child, "phs_section") &&
        !is.null(child$title) && nzchar(child$title)) {
      entries[[length(entries) + 1L]] <- list(
        position = i,
        title    = child$title
      )
    }
  }

  if (length(entries) == 0L) {
    return(list(aside = NULL, section_ids = character(0)))
  }

  # Generate stable, unique anchor IDs. Slug-from-title is human-
  # readable in the URL fragment (#year-trends > #section-3). The
  # de-duplication pass below appends -2, -3, etc. when two sections
  # share a title.
  raw_ids <- vapply(entries, function(e) {
    generate_nav_id(e$title)
  }, character(1))
  unique_ids <- ensure_unique_ids(raw_ids)

  # Position-keyed map so the materialise call site can look up the ID
  # for child index i without needing to know about titles or slugs.
  section_ids <- stats::setNames(
    unique_ids,
    vapply(entries, function(e) as.character(e$position), character(1))
  )

  # Build the link list. Each <li> wraps an <a href="#<id>"> bound to a
  # data-attribute carrying the section position - IntersectionObserver
  # uses the data attribute to look up the corresponding link when the
  # section enters the viewport.
  link_items <- lapply(seq_along(entries), function(k) {
    htmltools::tags$li(
      class = "phs-toc__item",
      htmltools::tags$a(
        class            = "phs-toc__link",
        href             = paste0("#", unique_ids[k]),
        `data-target-id` = unique_ids[k],
        entries[[k]]$title
      )
    )
  })

  # ARIA disclosure pattern: <button aria-expanded aria-controls> +
  # <nav id> with the [hidden] attribute. This is the same pattern as
  # phs-chart-controls.js, and lets us decouple the visibility state
  # from the breakpoint:
  #
  #   * At wide widths CSS hides the toggle and force-shows the nav,
  #     even if [hidden] was previously set by a narrow-viewport
  #     collapse. The user's collapse choice on narrow doesn't bleed
  #     into the wide-viewport visibility.
  #   * At narrow widths the toggle is visible and the nav respects
  #     [hidden] / aria-expanded as usual.
  #
  # `<details>` was considered first but its open-state attribute
  # persists across CSS-only breakpoint changes, which surfaced the
  # "collapse on narrow, resize wider, TOC stays hidden" bug. The
  # disclosure pattern gives us explicit control.
  # Stable IDs derived from the page slug - deterministic so the
  # toggle's `aria-controls` always matches the nav's `id`, snapshot
  # tests are reproducible, and hot-reload doesn't desync the pair.
  # Falls back to "page" if no id is available (defensive only - the
  # materialiser always provides one).
  id_suffix      <- if (is.null(page_id) || !nzchar(page_id)) "page" else page_id
  toc_heading_id <- paste0("phs-toc-heading-", id_suffix)
  toc_nav_id     <- paste0("phs-toc-nav-",     id_suffix)

  # Default state at narrow viewports is closed. At wide viewports the
  # CSS rule `.phs-toc > .phs-toc__nav { display: block }` force-shows
  # the nav regardless of [hidden], so wide-viewport users see the TOC
  # immediately. Narrow-viewport users start with the accordion
  # collapsed and explicitly open it via the toggle.
  aside <- htmltools::tags$aside(
    class = "phs-toc",
    htmltools::tags$button(
      type             = "button",
      class            = "phs-toc__toggle",
      `aria-expanded`  = "false",
      `aria-controls`  = toc_nav_id,
      htmltools::tags$span(
        class = "phs-toc__toggle-label",
        "On this page"
      ),
      # Chevron uses bsicons (same as `.phs-control-toggle`) so the
      # two accordion toggles share identical iconography. Spec is
      # owned by the bsicons SVG; size and rotation by CSS.
      htmltools::tags$span(
        class         = "phs-toc__toggle-chevron",
        `aria-hidden` = "true",
        bsicons::bs_icon("chevron-down")
      )
    ),
    htmltools::tags$nav(
      class             = "phs-toc__nav",
      id                = toc_nav_id,
      `aria-labelledby` = toc_heading_id,
      hidden            = NA,
      htmltools::tags$p(
        id    = toc_heading_id,
        class = "phs-toc__title",
        "On this page"
      ),
      htmltools::tags$ul(
        class = "phs-toc__list",
        link_items
      )
    )
  )

  list(aside = aside, section_ids = section_ids)
}


#' De-duplicate a character vector by appending -2, -3, etc.
#'
#' @description
#' Pure helper for unique anchor ID generation. Empty / whitespace
#' inputs are coerced to \code{"section"} so any caller can rely on
#' every position yielding a non-empty id.
#'
#' @param ids Character vector.
#' @return Character vector of the same length, with collisions
#'   resolved.
#' @keywords internal
ensure_unique_ids <- function(ids) {
  ids[!nzchar(ids)] <- "section"
  seen <- character(0)
  for (i in seq_along(ids)) {
    base <- ids[i]
    candidate <- base
    n <- 1L
    while (candidate %in% seen) {
      n <- n + 1L
      candidate <- paste0(base, "-", n)
    }
    ids[i] <- candidate
    seen <- c(seen, candidate)
  }
  ids
}


#' htmlDependency for the TOC IntersectionObserver script
#'
#' @description
#' Registers \code{phs-toc.js} once per app. The script attaches an
#' IntersectionObserver per \code{.phs-toc} sidebar present on the page,
#' updating \code{aria-current="location"} on the active link as the
#' user scrolls. The script is loaded once at the app level rather than
#' per TOC instance so the observer logic can dedupe across multiple
#' pages with TOCs.
#'
#' @return An \code{htmltools::htmlDependency}.
#' @keywords internal
phs_toc_dependency <- function() {
  htmltools::htmlDependency(
    name      = "phs-toc",
    version   = as.character(utils::packageVersion("phsshiny")),
    package   = "phsshiny",
    src       = "www/js",
    script    = "phs-toc.js",
    all_files = FALSE
  )
}
