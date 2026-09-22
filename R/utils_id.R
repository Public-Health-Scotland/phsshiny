#' Deterministic Content ID Generation
#'
#' @description
#' Generates unique, deterministic HTML IDs for content elements based on
#' their position in the page hierarchy. This ensures stable IDs without
#' requiring app producers to provide them manually.
#'
#' @param page_index Integer. 1-based position of the page in the app.
#' @param section_index Integer or \code{NULL}. 1-based position of the
#'   section within the page.
#' @param type Character. Content type identifier (e.g., \code{"kpi"},
#'   \code{"table"}, \code{"chart"}, \code{"text"}, \code{"custom"}).
#'   Default: \code{"item"}.
#' @param item_index Integer. 1-based position of the item within its
#'   parent section. Default: 1.
#'
#' @return Character string. A valid HTML ID (e.g., \code{"pg1-sec2-table1"}).
#'
#' @examples
#' \dontrun{
#' generate_content_id(1, 2, "table", 1)
#' # "pg1-sec2-table1"
#'
#' generate_content_id(3, NULL, "kpi", 2)
#' # "pg3-kpi2"
#' }
#'
#' @keywords internal
generate_content_id <- function(page_index, section_index = NULL,
                                type = "item", item_index = 1L) {
  parts <- paste0("pg", page_index)

  if (!is.null(section_index)) {
    parts <- paste0(parts, "-sec", section_index)
  }

  paste0(parts, "-", type, item_index)
}


#' Generate a Form Field ID from a Label
#'
#' @description
#' Converts a human-readable label into a snake_case ID suitable for use
#' as a Shiny input ID. Used by control input constructors when
#' the user omits the \code{id} parameter. IDs are framework plumbing,
#' not content, so they auto-generate by default. App producers only
#' need to set \code{id} explicitly when they want to address the
#' control programmatically (e.g. cross-page reads via
#' \code{phs_get_switch_value(id, page_id = ...)}).
#'
#' @param label Character. The field label to slugify.
#'
#' @return Character string. A snake_case ID (e.g., \code{"product_title"}).
#'   Returns a non-empty fallback (\code{"input"}) if the slugified label
#'   is empty so downstream `paste0(prefix, id)` keys never collide on
#'   the empty string.
#'
#' @examples
#' \dontrun{
#' generate_form_id("Product Title")
#' # "product_title"
#'
#' generate_form_id("Contact Email Address")
#' # "contact_email_address"
#' }
#'
#' @keywords internal
generate_form_id <- function(label) {
  id <- tolower(label)
  id <- gsub("[[:space:]]+", "_", id)
  id <- gsub("[^a-z0-9_]", "", id)
  id <- gsub("_{2,}", "_", id)
  id <- gsub("^_|_$", "", id)
  if (!nzchar(id)) "input" else id
}


#' Resolve a Filter / Switch ID from \code{id} + \code{label}
#'
#' @description
#' Centralised resolver used by every control (e.g. filter / switch)
#' constructor. Returns the explicit id if the caller provided one,
#' otherwise slugifies the label. Validates the result so downstream can
#' trust that an id exists and is well-formed.
#'
#' Uniqueness across sibling controls is checked separately at
#' materialise time inside \code{materialise.phs_control_panel}.
#'
#' @param id Character or \code{NULL}. The user-provided id.
#' @param label Character. The user-provided label (required even when
#'   id is supplied, so we can produce a useful error message).
#' @param arg_name Character. Display name of the caller's id parameter
#'   for error messages (defaults to \code{"id"}).
#'
#' @return Character. A valid, non-empty id.
#'
#' @keywords internal
resolve_descriptor_id <- function(id, label, arg_name = "id") {
  if (is.null(id)) {
    if (missing(label) || is.null(label) || !nzchar(label)) {
      stop(sprintf(
        paste0(
          "Cannot auto-generate `%s` because `label` is empty. ",
          "Either provide `label`, or pass an explicit `%s`."
        ),
        arg_name, arg_name
      ), call. = FALSE)
    }
    return(generate_form_id(label))
  }
  validate_string(id, arg_name)
  id
}


#' Validate descriptor-id uniqueness within a panel scope
#'
#' @description
#' Called by materialisers, e.g. \code{materialise.phs_control_panel} to
#' catch explicit-id collisions early, before the duplicates produce
#' silently-overwritten \code{session$userData} reactives. Auto-generated
#' ids occasionally collide too (two filters with identical labels);
#' the same error catches those.
#'
#' @param descriptors A list of control input descriptors, each with an
#'   \code{$id} field.
#' @param scope_label Character. Human-readable scope name for the error
#'   message ("control panel", "form", ...).
#'
#' @return Invisibly the input list (when valid). Errors with a list of
#'   the colliding ids otherwise.
#'
#' @keywords internal
validate_descriptor_ids <- function(descriptors, scope_label = "control panel") {
  ids <- vapply(descriptors, function(d) d$id %||% "", character(1))
  dupes <- unique(ids[duplicated(ids) & nzchar(ids)])
  if (length(dupes) == 0L) {
    return(invisible(descriptors))
  }

  stop(sprintf(
    paste0(
      "Duplicate descriptor ids in this %s: %s.\n",
      "Each filter, switch, or input needs a unique id within a panel.\n",
      "IDs auto-generate from `label` by default.\n",
      "Either rename the labels or pass an explicit `id` to one of them."
    ),
    scope_label,
    paste(sprintf('"%s"', dupes), collapse = ", ")
  ), call. = FALSE)
}


#' Refuse two different declarations that share an id
#'
#' @description
#' The same declaration object held by several components is one dataset.
#' Two distinct objects with one id would make sharing return the wrong
#' data, so that is an error naming the id. Empty ids cannot occur,
#' because \code{\link{phs_data}()} refuses them at construction.
#'
#' @param declarations A list of \code{phs_data} objects.
#' @return \code{declarations}, invisibly.
#' @keywords internal
validate_data_layer_ids <- function(declarations) {
  ids <- vapply(declarations, function(d) d$id, character(1))
  for (id in unique(ids)) {
    same <- declarations[ids == id]
    distinct <- Filter(function(d) !identical(d, same[[1L]]), same)
    if (length(distinct) > 0L) {
      stop(
        sprintf(
          paste0(
            "Two different datasets are declared with the id '%s'. ",
            "Give one of them another id."
          ),
          id
        ),
        call. = FALSE
      )
    }
  }
  invisible(declarations)
}


#' Validate Page IDs for Uniqueness and Reserved Name Conflicts
#'
#' @description
#' Checks all page IDs in the materialised page results for two problems
#' that would break URL-based routing:
#'
#' \enumerate{
#'   \item **Duplicate IDs** - two pages share the same ID and therefore the
#'     same URL. Only the first page in the list will be reachable via direct
#'     link or the browser Back button.
#'   \item **Reserved ID conflicts** - a user-defined page uses an ID that is
#'     reserved for an auto-generated compliance or system page (e.g.
#'     \code{"about-data"}, \code{"accessibility"}, \code{"privacy"}). The
#'     compliance page will silently shadow the user page or vice-versa.
#' }
#'
#' IDs are not known until after \code{\link{materialise}()} has run because
#' auto-generated IDs are derived from page titles during materialisation.
#' Call this function immediately after materialising content pages, before
#' assembling the UI.
#'
#' @param page_results List. The output of \code{lapply(content_pages, materialise)}.
#'   Each element must have a \code{$page_id} field and optionally a
#'   \code{$child_pages} list for topic pages.
#'
#' @return Invisibly returns the character vector of all collected page IDs.
#'   Called for its side-effect (stopping on conflict).
#'
#' @keywords internal
validate_page_ids <- function(page_results) {
  # Recursively collect all leaf page IDs.
  # Topics expose child pages via $child_pages; we recurse into them and skip
  # the topic's own ID (topics are dropdown menus, not routable pages).
  collect_ids <- function(results) {
    ids <- character(0)
    for (r in results) {
      if (!is.null(r$child_pages)) {
        ids <- c(ids, collect_ids(r$child_pages))
      } else if (!is.null(r$page_id)) {
        ids <- c(ids, r$page_id)
      }
    }
    ids
  }

  all_ids <- collect_ids(page_results)

  # ── Duplicate check ────────────────────────────────────────────────────────
  dupes <- unique(all_ids[duplicated(all_ids)])
  if (length(dupes) > 0) {
    stop(
      "Duplicate page IDs detected: ", paste(dupes, collapse = ", "), ".\n",
      "Each page must have a unique ID. Two pages with the same ID share\n",
      "the same URL, making only the first one reachable via direct link.\n",
      "Use the `id` parameter on phs_page() to set an explicit unique ID.",
      call. = FALSE
    )
  }

  # ── Reserved ID check ──────────────────────────────────────────────────────
  # PAGE_ID_HOME ("home") is intentionally used by phs_home_page() - exclude it.
  # All other route constants are auto-generated system pages that would
  # conflict with any user page sharing the same ID.
  reserved_ids <- c(
    PAGE_ID_ABOUT, PAGE_ID_DATA, PAGE_ID_STATISTICS, PAGE_ID_METADATA,
    PAGE_ID_ACCESSIBILITY, PAGE_ID_PRIVACY, PAGE_ID_COOKIES,
    PAGE_ID_TERMS, PAGE_ID_CONTACT
  )

  # Only check non-home IDs - home is always the home page.
  user_ids <- all_ids[all_ids != PAGE_ID_HOME]
  conflicts <- intersect(user_ids, reserved_ids)
  if (length(conflicts) > 0) {
    stop(
      "Page ID", if (length(conflicts) > 1) "s" else "", " conflict",
      if (length(conflicts) == 1) "s" else "",
      " with reserved system page name",
      if (length(conflicts) > 1) "s" else "", ": ",
      paste(conflicts, collapse = ", "), ".\n",
      "These IDs are reserved for auto-generated compliance pages.\n",
      "Reserved IDs: ", paste(sort(reserved_ids), collapse = ", "), ".\n",
      "Use the `id` parameter on phs_page() to set a different ID,\n",
      "or rename the page so its title does not slugify to a reserved name.",
      call. = FALSE
    )
  }

  invisible(all_ids)
}


#' Slugify a title (in development)
#'
#' @description
#' Lower-cases a human-readable title and reduces it to a deterministic
#' slug containing only \code{[a-z0-9-]}: whitespace and underscores
#' become hyphens, every other character is stripped, runs of hyphens
#' collapse, and leading/trailing hyphens are trimmed. The restricted
#' alphabet is what makes a slug safe to use as both an element id and a
#' URL segment.
#'
#' @param title Character. The human-readable title to slugify.
#' @return Character string. A slug like \code{"vaccination-uptake"}, or
#'   \code{"page"} when the title has no characters left once stripping
#'   is done (e.g. it was empty, or made up entirely of punctuation).
#' @keywords internal
nav_slug <- function(title) {
  slug <- tolower(title)
  slug <- gsub("[[:space:]_]+", "-", slug)
  slug <- gsub("[^a-z0-9-]", "", slug)
  slug <- gsub("-{2,}", "-", slug)
  slug <- gsub("^-|-$", "", slug)
  # Non-empty fallback, matching generate_form_id(). An empty slug would
  # otherwise yield shiny::NS(""), id="main-content-", and an empty
  # route-registry key - each of which breaks namespacing or routing for
  # that page.
  if (!nzchar(slug)) "page" else slug
}


#' Generate a navigation ID from a title (in development)
#'
#' @description
#' Slugifies a title into a deterministic, **id-safe** identifier suitable
#' for \code{shiny::NS()} namespaces, DOM element ids and
#' \code{bslib::nav_panel(value = )}. When scoped under a parent the join
#' uses \code{"__"} (double underscore), which a slug can never contain, so
#' the result is unambiguous and free of the \code{"/"} that is illegal in
#' CSS selectors and Shiny output ids. The matching pretty URL is produced
#' separately by \code{\link{generate_route_path}()}.
#'
#' @param title Character. The human-readable title to slugify.
#' @param parent Character or \code{NULL}. Parent id for hierarchy. When
#'   provided, the result is \code{"parent__slug"}.
#'
#' @return Character string, e.g. \code{"vaccination-uptake"} or
#'   \code{"vaccination-uptake__flu"}.
#'
#' @examples
#' \dontrun{
#' generate_nav_id("Vaccination Uptake")
#' # "vaccination-uptake"
#'
#' generate_nav_id("Flu", parent = "vaccination-uptake")
#' # "vaccination-uptake__flu"
#' }
#'
#' @seealso \code{\link{generate_route_path}()}
#' @keywords internal
generate_nav_id <- function(title, parent = NULL) {
  slug <- nav_slug(title)
  if (!is.null(parent) && nzchar(parent)) {
    paste0(parent, "__", slug)
  } else {
    slug
  }
}


#' Generate a URL route path from a title (in development)
#'
#' @description
#' Slugifies a title into the **URL-facing** route path. Scoped pages join
#' with \code{"/"} so the address bar shows a hierarchical path
#' (\code{/#/topic/page}). This is the presentation counterpart to
#' \code{\link{generate_nav_id}()}: the id is what the DOM and Shiny see,
#' the route is what the user sees. The route registry maps one to the
#' other (see \code{R/build_app_core.R}).
#'
#' @param title Character. The human-readable title to slugify.
#' @param parent Character or \code{NULL}. Parent route for hierarchy. When
#'   provided, the result is \code{"parent/slug"}.
#'
#' @return Character string, e.g. \code{"vaccination-uptake"} or
#'   \code{"vaccination-uptake/flu"}.
#'
#' @seealso \code{\link{generate_nav_id}()}
#' @keywords internal
generate_route_path <- function(title, parent = NULL) {
  slug <- nav_slug(title)
  if (!is.null(parent) && nzchar(parent)) {
    paste0(parent, "/", slug)
  } else {
    slug
  }
}
