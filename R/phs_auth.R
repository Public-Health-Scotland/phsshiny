#' Authentication and identity
#'
#' @description
#' Authentication configuration and identity resolution for PHS Shiny apps.
#' Supports Posit Connect session-based authentication and a permissive
#' "none" mode for development.
#'
#' Identity is stored in \code{session$userData$phs_user} as a reactive that
#' returns a list with \code{username}, \code{groups}, and \code{role}.
#'
#' @name phs-auth
#' @keywords internal
NULL


# ==============================================================================
# Auth matchers
# ==============================================================================

#' Role matcher
#'
#' @description
#' Creates a matcher that checks whether the current user has a specific role.
#'
#' @param value Character. The role name to match against.
#'
#' @return A \code{phs_auth_matcher} object.
#' @export
#'
#' @examples
#' role("admin")
#' role("viewer")
role <- function(value) {
  validate_string(value, "value")
  structure(list(type = "role", value = value), class = "phs_auth_matcher")
}


#' Group matcher
#'
#' @description
#' Creates a matcher that checks whether the current user belongs to a specific
#' group (e.g., an Active Directory or Connect group).
#'
#' @param value Character. The group name to match against.
#'
#' @return A \code{phs_auth_matcher} object.
#' @export
#'
#' @examples
#' group("nhs-lothian")
group <- function(value) {
  validate_string(value, "value")
  structure(list(type = "group", value = value), class = "phs_auth_matcher")
}


#' User matcher
#'
#' @description
#' Creates a matcher that checks whether the current user has a specific
#' username.
#'
#' @param value Character. The username to match against.
#'
#' @return A \code{phs_auth_matcher} object.
#' @export
#'
#' @examples
#' user("jane.smith")
user <- function(value) {
  validate_string(value, "value")
  structure(list(type = "user", value = value), class = "phs_auth_matcher")
}


#' Check if a matcher matches a user identity
#'
#' @param matcher A \code{phs_auth_matcher}.
#' @param identity A list with \code{username}, \code{groups}, and \code{role}.
#'
#' @return Logical.
#' @keywords internal
matcher_matches <- function(matcher, identity) {
  if (!inherits(matcher, "phs_auth_matcher")) {
    stop("Expected a phs_auth_matcher (created by role(), group(), or user())", call. = FALSE)
  }
  switch(matcher$type,
    "role"  = identical(identity$role, matcher$value),
    "group" = matcher$value %in% (identity$groups %||% character(0)),
    "user"  = identical(identity$username, matcher$value),
    FALSE
  )
}


#' Check if any matchers match
#'
#' @param matchers List of \code{phs_auth_matcher} objects, or a single matcher.
#' @param identity A list with \code{username}, \code{groups}, \code{role}.
#'
#' @return Logical. TRUE if any matcher matches.
#' @keywords internal
any_matcher_matches <- function(matchers, identity) {
  if (inherits(matchers, "phs_auth_matcher")) matchers <- list(matchers)
  any(vapply(matchers, matcher_matches, logical(1), identity = identity))
}
