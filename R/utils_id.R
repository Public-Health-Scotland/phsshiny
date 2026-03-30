#' Deterministic Content ID Generation
#'
#' @description
#' Generates unique, deterministic HTML IDs for content elements based on
#' their position in the page hierarchy. This ensures stable IDs without
#' requiring analysts to provide them manually.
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
#' as a Shiny input ID. Used by form input constructors when the user
#' omits the \code{id} parameter.
#'
#' @param label Character. The field label to slugify.
#'
#' @return Character string. A snake_case ID (e.g., \code{"product_title"}).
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
  id
}


#' Generate a Navigation ID from a Title
#'
#' @description
#' Slugifies a human-readable title into a URL-safe, deterministic ID
#' suitable for navigation targeting. Optionally scopes the ID under a
#' parent for hierarchical topic/page routing.
#'
#' @param title Character. The human-readable title to slugify.
#' @param parent Character or \code{NULL}. Parent slug for hierarchy.
#'   When provided, the result is \code{"parent/slug"}.
#'
#' @return Character string. A slug like \code{"vaccination-uptake"} or
#'   \code{"vaccination-uptake/flu"}.
#'
#' @examples
#' \dontrun{
#' generate_nav_id("Vaccination Uptake")
#' # "vaccination-uptake"
#'
#' generate_nav_id("Flu", parent = "vaccination-uptake")
#' # "vaccination-uptake/flu"
#' }
#'
#' @keywords internal
generate_nav_id <- function(title, parent = NULL) {
  slug <- tolower(title)
  slug <- gsub("[[:space:]_]+", "-", slug)
  slug <- gsub("[^a-z0-9-]", "", slug)
  slug <- gsub("-{2,}", "-", slug)
  slug <- gsub("^-|-$", "", slug)

  if (!is.null(parent) && nzchar(parent)) {
    paste0(parent, "/", slug)
  } else {
    slug
  }
}
