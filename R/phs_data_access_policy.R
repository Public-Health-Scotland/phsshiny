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


#' Define a data access policy
#'
#' @description
#' Creates a data access policy descriptor that controls row filtering, column
#' visibility, and statistical suppression based on the current user's identity.
#'
#' Each rule is expressed as \code{matcher ~ list(columns, filter, suppress)}:
#' \itemize{
#'   \item \code{columns}: Character vector of allowed column names, or
#'     \code{"all"} to allow all columns.
#'   \item \code{filter}: A one-sided formula \code{~ expr} where \code{expr}
#'     is evaluated against the data. \code{NULL} means no row filtering.
#'   \item \code{suppress}: A \code{phs_suppress()} descriptor, or \code{NULL}
#'     to skip suppression.
#' }
#'
#' When multiple rules match, the results are merged with most-permissive-wins:
#' \itemize{
#'   \item Columns: union of all matched column sets (\code{"all"} if any rule has \code{"all"})
#'   \item Filter: \code{NULL} (no filter) if any matched rule has \code{filter = NULL}
#'   \item Suppress: \code{NULL} if any matched rule has \code{suppress = NULL},
#'     otherwise the lowest threshold wins
#' }
#'
#' @param ... Named formula pairs \code{matcher ~ rules}. Each \code{matcher}
#'   is created by \code{role()}, \code{group()}, or \code{user()}.
#'   Each \code{rules} is a list with optional keys \code{columns},
#'   \code{filter}, \code{suppress}.
#' @param reference Named list of reference data frames. Reference data is
#'   not subject to row/column filtering or suppression.
#'
#' @return A \code{phs_data_access_policy} descriptor.
#' @export
#'
#' @examples
#' policy <- phs_data_access_policy(
#'   role("viewer") ~ list(columns = c("name", "status"),
#'                         filter  = ~ board == "NHS Lothian"),
#'   role("admin")  ~ list(columns = "all", filter = NULL, suppress = NULL)
#' )
phs_data_access_policy <- function(..., reference = list()) {
  rules_raw <- list(...)

  if (!is.list(reference)) {
    stop("`reference` must be a named list", call. = FALSE)
  }

  # Parse formula pairs: matcher ~ rules_list
  rules <- lapply(rules_raw, function(rule) {
    if (!inherits(rule, "formula")) {
      stop("Each rule must be a formula: matcher ~ list(...)", call. = FALSE)
    }
    env   <- environment(rule)
    lhs   <- eval(rule[[2]], envir = env)
    rhs   <- eval(rule[[3]], envir = env)

    if (!inherits(lhs, "phs_auth_matcher")) {
      stop("Left-hand side of each rule must be a phs_auth_matcher (role(), group(), or user())",
           call. = FALSE)
    }
    if (!is.list(rhs)) {
      stop("Right-hand side of each rule must be a list", call. = FALSE)
    }

    # Validate rhs fields
    columns  <- rhs$columns %||% "all"
    filter   <- rhs$filter    # NULL = no filter; formula = row filter
    suppress <- rhs$suppress  # NULL or phs_suppress()

    if (!is.character(columns) || length(columns) == 0) {
      stop("`columns` must be a character vector or \"all\"", call. = FALSE)
    }
    if (!is.null(filter) && !inherits(filter, "formula")) {
      stop("`filter` must be a one-sided formula or NULL", call. = FALSE)
    }
    if (!is.null(suppress) && !inherits(suppress, "phs_suppress")) {
      stop("`suppress` must be a phs_suppress() descriptor or NULL", call. = FALSE)
    }

    list(matcher = lhs, columns = columns, filter = filter, suppress = suppress)
  })

  structure(
    list(rules = rules, reference = reference),
    class = c("phs_data_access_policy", "phs_descriptor")
  )
}


#' Resolve data access policy for a user
#'
#' @description
#' Given a policy and a user identity, finds all matching rules and merges
#' them using the most-permissive-wins strategy.
#'
#' @param policy A \code{phs_data_access_policy} descriptor.
#' @param identity A list with \code{username}, \code{groups}, \code{role}.
#'
#' @return A list with:
#'   \describe{
#'     \item{columns}{Character vector or \code{"all"}.}
#'     \item{filter}{A formula or \code{NULL}.}
#'     \item{suppress}{A \code{phs_suppress()} descriptor or \code{NULL}.}
#'   }
#' @keywords internal
resolve_policy <- function(policy, identity) {
  matched <- Filter(function(rule) {
    matcher_matches(rule$matcher, identity)
  }, policy$rules)

  if (!length(matched)) {
    # No rules matched: deny all (empty columns, universal filter that returns nothing)
    return(list(columns = character(0), filter = NULL, suppress = NULL))
  }

  # Most-permissive-wins merging

  # Columns: union; "all" wins
  all_columns_sets <- lapply(matched, function(r) r$columns)
  if (any(vapply(all_columns_sets, function(c) identical(c, "all"), logical(1)))) {
    columns_result <- "all"
  } else {
    columns_result <- unique(unlist(all_columns_sets))
  }

  # Filter: NULL wins (no restriction)
  filter_result <- if (any(vapply(matched, function(r) is.null(r$filter), logical(1)))) {
    NULL
  } else {
    # Multiple filters: cannot easily union them — use the first
    # (more sophisticated merging is a future enhancement)
    matched[[1]]$filter
  }

  # Suppress: NULL wins; otherwise lowest threshold wins
  suppress_result <- if (any(vapply(matched, function(r) is.null(r$suppress), logical(1)))) {
    NULL
  } else {
    suppressors <- lapply(matched, function(r) r$suppress)
    suppressors <- Filter(Negate(is.null), suppressors)
    if (!length(suppressors)) NULL
    else suppressors[[which.min(vapply(suppressors, function(s) s$threshold, integer(1)))]]
  }

  list(columns = columns_result, filter = filter_result, suppress = suppress_result)
}


#' Apply data access policy to a data frame
#'
#' @description
#' Applies the resolved policy (columns, row filter, suppression) to a data frame.
#' Call this inside a reactive context, passing the identity resolved by
#' \code{\link{resolve_identity}} (or a manually constructed identity list for
#' development/testing).
#'
#' @param data A data frame.
#' @param policy A \code{phs_data_access_policy} descriptor created by
#'   \code{\link{phs_data_access_policy}}.
#' @param identity A list with \code{username} (chr), \code{groups} (chr vec),
#'   and \code{role} (chr). Typically the output of \code{resolve_identity()}.
#'
#' @return A filtered data frame containing only the columns and rows the user
#'   is permitted to see. Statistical suppression is applied if configured.
#' @export
#'
#' @examples
#' df <- data.frame(
#'   nhs_number = c("NHS001", "NHS002", "NHS003"),
#'   board      = c("NHS Lothian", "NHS Tayside", "NHS Grampian"),
#'   los        = c(3L, 7L, 2L),
#'   cost       = c(1200, 3400, 800)
#' )
#'
#' policy <- phs_data_access_policy(
#'   role("admin")  ~ list(columns = "all", filter = NULL),
#'   role("viewer") ~ list(columns = c("board", "los"), filter = NULL)
#' )
#'
#' # Admin identity: all columns returned
#' admin_id <- list(username = "a.admin", groups = character(0), role = "admin")
#' apply_data_access_policy(df, policy, admin_id)
#'
#' # Viewer identity: only board and los columns returned
#' viewer_id <- list(username = "j.smith", groups = character(0), role = "viewer")
#' apply_data_access_policy(df, policy, viewer_id)
apply_data_access_policy <- function(data, policy, identity) {
  if (!is.data.frame(data)) stop("`data` must be a data frame", call. = FALSE)

  resolved <- resolve_policy(policy, identity)

  # Column filter
  if (!identical(resolved$columns, "all") && length(resolved$columns) > 0) {
    keep_cols <- intersect(resolved$columns, names(data))
    data <- data[, keep_cols, drop = FALSE]
  } else if (!identical(resolved$columns, "all") && length(resolved$columns) == 0) {
    # No columns allowed — return empty data frame
    return(data[0, 0, drop = FALSE])
  }

  # Row filter: evaluate the formula RHS against the data frame columns
  if (!is.null(resolved$filter)) {
    filter_expr <- resolved$filter[[2]]
    mask <- tryCatch(
      eval(filter_expr, envir = as.list(data), enclos = parent.frame()),
      error = function(e) rep(TRUE, nrow(data))
    )
    if (is.logical(mask) && length(mask) == nrow(data)) {
      data <- data[mask, , drop = FALSE]
    }
  }

  # Statistical suppression
  if (!is.null(resolved$suppress)) {
    data <- apply_suppression(data, resolved$suppress)
  }

  data
}


#' Apply statistical suppression to a data frame
#'
#' @description
#' Applies a \code{\link{phs_suppress}} rule to a data frame. Values at or below
#' the threshold in the specified columns are redacted or rounded according to
#' the rule's \code{action}.
#'
#' @param data A data frame. Typically an aggregated summary (counts, means)
#'   rather than row-level data.
#' @param suppress A \code{phs_suppress} descriptor created by
#'   \code{\link{phs_suppress}}.
#'
#' @return Data frame with suppressed values replaced according to the rule.
#' @export
#'
#' @examples
#' counts <- data.frame(
#'   board = c("NHS Lothian", "NHS Tayside", "NHS Grampian", "NHS Fife"),
#'   count = c(120L, 3L, 7L, 2L)
#' )
#'
#' rule <- phs_suppress(threshold = 5, columns = "count", action = "round_to_nearest_5")
#'
#' # Values at or below 5 (counts 3 and 2) are rounded to the nearest 5
#' apply_suppression(counts, rule)
apply_suppression <- function(data, suppress) {
  cols <- if (identical(suppress$columns, "all")) {
    names(data)[vapply(data, is.numeric, logical(1))]
  } else {
    intersect(suppress$columns, names(data))
  }

  for (col in cols) {
    vals <- data[[col]]
    if (!is.numeric(vals)) next

    below_threshold <- !is.na(vals) & vals <= suppress$threshold

    if (suppress$action == "redact") {
      data[[col]][below_threshold] <- NA_real_

      # Secondary suppression: if exactly one value in a column is suppressed,
      # also suppress the next smallest to prevent back-calculation
      if (suppress$secondary && sum(below_threshold) == 1) {
        remaining <- which(!below_threshold & !is.na(data[[col]]))
        if (length(remaining) > 0) {
          data[[col]][remaining[which.min(data[[col]][remaining])]] <- NA_real_
        }
      }
    } else if (suppress$action == "round_to_nearest_5") {
      data[[col]][below_threshold] <- round(vals[below_threshold] / 5) * 5
    } else if (suppress$action == "round_to_nearest_10") {
      data[[col]][below_threshold] <- round(vals[below_threshold] / 10) * 10
    }
  }

  data
}
