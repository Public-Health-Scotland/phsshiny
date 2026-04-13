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


# ==============================================================================
# Auth configuration
# ==============================================================================

#' Configure authentication
#'
#' @description
#' Creates an auth configuration descriptor. When passed to
#' \code{build_app_core()}, the framework resolves the current user's identity
#' from the Shiny session and makes it available in
#' \code{session$userData$phs_user}.
#'
#' @param provider Character. One of \code{"connect"} (read identity from
#'   Posit Connect session headers) or \code{"none"} (development mode:
#'   returns a permissive admin identity).
#' @param roles Character vector. All valid role names. Used for validation.
#' @param default_role Character. Role assigned when no role can be resolved.
#'   Must be in \code{roles}.
#' @param role_source Function or \code{NULL}. A function
#'   \code{function(username, groups)} that returns the role string for a
#'   given user. If \code{NULL}, \code{default_role} is always used.
#'
#' @return A \code{phs_auth_config} descriptor.
#' @export
#'
#' @examples
#' phs_auth(
#'   provider = "connect",
#'   roles = c("viewer", "owner", "admin"),
#'   default_role = "viewer",
#'   role_source = function(username, groups) {
#'     if ("phs-admins" %in% groups) "admin"
#'     else if ("phs-owners" %in% groups) "owner"
#'     else "viewer"
#'   }
#' )
phs_auth <- function(provider = c("connect", "none"),
                     roles = c("viewer", "admin"),
                     default_role = roles[[1]],
                     role_source = NULL) {
  provider <- match.arg(provider)
  if (!is.character(roles) || length(roles) == 0) {
    stop("`roles` must be a non-empty character vector", call. = FALSE)
  }
  validate_string(default_role, "default_role")
  if (!default_role %in% roles) {
    stop(sprintf("`default_role` ('%s') must be one of: %s",
                 default_role, paste(roles, collapse = ", ")), call. = FALSE)
  }
  if (!is.null(role_source) && !is.function(role_source)) {
    stop("`role_source` must be a function or NULL", call. = FALSE)
  }

  structure(
    list(
      provider     = provider,
      roles        = roles,
      default_role = default_role,
      role_source  = role_source
    ),
    class = c("phs_auth_config", "phs_descriptor")
  )
}


#' Resolve user identity from session
#'
#' @description
#' Called during server initialisation to resolve the current user's identity.
#' Returns a list with \code{username}, \code{groups}, and \code{role}.
#'
#' For \code{provider = "connect"}: reads \code{session$request} headers
#' (\code{HTTP_SHINYPROXY_USERNAME} / \code{SHINYPROXY_USERNAME} /
#' \code{HTTP_SHINY_SERVER_LOGIN_USERNAME}).
#' For \code{provider = "none"}: returns a permissive dev identity.
#'
#' @param auth_config A \code{phs_auth_config} or \code{NULL}.
#' @param session Shiny session.
#'
#' @return Named list: \code{username} (chr), \code{groups} (chr vec), \code{role} (chr).
#' @keywords internal
resolve_identity <- function(auth_config, session) {
  if (is.null(auth_config)) {
    return(list(username = "anonymous", groups = character(0), role = "viewer"))
  }

  if (auth_config$provider == "none") {
    return(list(
      username = "dev.user",
      groups   = character(0),
      role     = auth_config$roles[[length(auth_config$roles)]] # most permissive (last)
    ))
  }

  # Connect provider: read from request environment
  req <- session$request
  username <- req$HTTP_SHINYPROXY_USERNAME %||%
              req$SHINYPROXY_USERNAME %||%
              req$HTTP_SHINY_SERVER_LOGIN_USERNAME %||%
              "anonymous"

  groups_raw <- req$HTTP_SHINYPROXY_USERGROUPS %||%
                req$SHINYPROXY_USERGROUPS %||%
                ""
  groups <- if (nchar(groups_raw) > 0) {
    trimws(strsplit(groups_raw, ",", fixed = TRUE)[[1]])
  } else {
    character(0)
  }

  role <- auth_config$default_role
  if (is.function(auth_config$role_source)) {
    resolved <- tryCatch(
      auth_config$role_source(username, groups),
      error = function(e) NULL
    )
    if (!is.null(resolved) && is.character(resolved) &&
        length(resolved) == 1 && resolved %in% auth_config$roles) {
      role <- resolved
    }
  }

  list(username = username, groups = groups, role = role)
}
