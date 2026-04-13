#' Data access policy
#'
#' @description
#' Declarative data access policy for controlling which rows and columns
#' are visible to users based on their identity (role, group, or username).
#'
#' Policies are defined as a series of matcher-rules pairs. All rules that
#' match the current user are merged using the most-permissive-wins strategy.
#' Statistical suppression can be applied after row/column filtering.
#'
#' @name phs-data-access-policy
#' @keywords internal
NULL


#' Statistical suppression rule
#'
#' @description
#' Defines a suppression rule for small-count data. Values below the threshold
#' in the specified columns are redacted or rounded to protect identities.
#'
#' @param threshold Integer. Values at or below this number are suppressed.
#'   Defaults to 5.
#' @param columns Character vector. Column names to check. Use \code{"all"} to
#'   check all numeric columns.
#' @param action Character. One of \code{"redact"} (replace with \code{NA}),
#'   \code{"round_to_nearest_5"}, or \code{"round_to_nearest_10"}.
#' @param secondary Logical. Apply secondary suppression to prevent back-
#'   calculation when a single value is suppressed in a row/group. Defaults
#'   to \code{TRUE}.
#'
#' @return A \code{phs_suppress} descriptor.
#' @export
#'
#' @examples
#' phs_suppress(threshold = 5, columns = "count", action = "redact")
phs_suppress <- function(threshold = 5L,
                         columns = "all",
                         action = c("redact", "round_to_nearest_5", "round_to_nearest_10"),
                         secondary = TRUE) {
  action <- match.arg(action)
  if (!is.numeric(threshold) || length(threshold) != 1 || threshold < 0) {
    stop("`threshold` must be a non-negative number", call. = FALSE)
  }
  if (!is.character(columns) || length(columns) == 0) {
    stop("`columns` must be a non-empty character vector or \"all\"", call. = FALSE)
  }
  if (!is.logical(secondary) || length(secondary) != 1) {
    stop("`secondary` must be TRUE or FALSE", call. = FALSE)
  }

  structure(
    list(
      threshold = as.integer(threshold),
      columns   = columns,
      action    = action,
      secondary = secondary
    ),
    class = c("phs_suppress", "phs_descriptor")
  )
}
