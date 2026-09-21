# Severities, weakest first. The order is the whole comparison, so it
# lives in one place rather than being spelled out at each site.
.phs_severities <- c("note", "warning", "error")

phs_finding <- function(severity, message, dataset = NA_character_) {
  list(severity = severity, message = message, dataset = dataset)
}

#' Check an application before it is deployed
#'
#' @description
#' Answers what an application declares, what carries a contract, and what
#' cannot be reached, without starting it. This is what a deployment
#' pipeline calls, and it is the reason a deployed application can stay
#' silent about a contract mismatch. The question was asked and answered
#' before anyone read a page.
#'
#' With \code{read_data = FALSE}, the default, no rows are read and no
#' function or pin origin is called. A declared file must still exist when
#' the application is built, because the build stops and names the dataset
#' when one does not, so the check runs where the data files are present.
#' With \code{read_data = TRUE} every declared dataset is read and compared
#' against its contract.
#'
#' @param app An application built by \code{\link{phs_app}()} or one of
#'   the templates.
#' @param read_data Logical. Read each declared dataset and check it
#'   against its contract. Default \code{FALSE}.
#' @param stop_on Character or \code{NULL}. A severity, one of
#'   \code{"note"}, \code{"warning"} or \code{"error"}. When any finding
#'   reaches it, the function stops, which fails the script that called
#'   it. Default \code{NULL}, meaning the findings are returned whatever
#'   they say.
#'
#' @return A list of findings with the class \code{phs_app_findings}, each
#'   a list of \code{severity}, \code{message} and \code{dataset}.
#'
#' @seealso \code{\link{phs_data}()}, which declares the datasets this
#'   function reports on, and \code{\link{check_data_contract}()}, the
#'   comparison behind every finding \code{read_data = TRUE} produces.
#'
#' @examples
#' app <- phs_app(
#'   title = "Example",
#'   home_page = phs_home_page(phs_text("Hello"))
#' )
#' phs_check_app(app)
#' @export
phs_check_app <- function(app, read_data = FALSE, stop_on = NULL) {
  info <- attr(app, "phs_app_info")
  if (is.null(info)) {
    stop(
      "`app` must be an application built by phsshiny, such as phs_app().",
      call. = FALSE
    )
  }
  validate_logical(read_data, "read_data")
  if (!is.null(stop_on)) {
    validate_choice(stop_on, "stop_on", .phs_severities)
  }

  # The registry is keyed by dataset id, and those names would otherwise
  # be carried onto the findings themselves.
  findings <- unlist(
    lapply(info$data, function(d) check_declaration(d, read_data)),
    recursive = FALSE, use.names = FALSE
  )
  findings <- c(findings %||% list(), summary_notes(info$summary))
  findings <- structure(findings, class = "phs_app_findings")

  if (!is.null(stop_on)) {
    reached <- vapply(findings, function(f) {
      match(f$severity, .phs_severities) >= match(stop_on, .phs_severities)
    }, logical(1))
    if (any(reached)) {
      stop(
        sprintf(
          "phs_check_app() found %d finding(s) at or above '%s':\n%s",
          sum(reached), stop_on,
          paste(sprintf(
            "- [%s] %s",
            vapply(findings[reached], `[[`, character(1), "severity"),
            vapply(findings[reached], `[[`, character(1), "message")
          ), collapse = "\n")
        ),
        call. = FALSE
      )
    }
  }
  findings
}


# One declaration's findings. Origin first, because a dataset that cannot
# be reached makes every later question about it moot.
check_declaration <- function(declaration, read_data) {
  name <- declaration$name
  reachable <- tryCatch(
    {
      check_origin_exists(declaration)
      TRUE
    },
    error = function(e) conditionMessage(e)
  )
  if (!isTRUE(reachable)) {
    return(list(phs_finding("error", reachable, name)))
  }

  contract <- tryCatch(
    contract_object(declaration),
    error = function(e) conditionMessage(e)
  )
  if (is.character(contract)) {
    return(list(phs_finding("error", contract, name)))
  }
  if (is.null(contract)) {
    return(list(phs_finding(
      "warning",
      sprintf(
        "Dataset '%s' has no contract, so nothing describes what it should contain.",
        name
      ),
      name
    )))
  }
  if (!read_data) {
    return(list())
  }

  rows <- read_rows_for_gate(declaration)
  if (inherits(rows, "condition")) {
    return(list(phs_finding(
      "error",
      sprintf("Dataset '%s' could not be read. %s", name, conditionMessage(rows)),
      name
    )))
  }
  lapply(check_data_contract(rows, contract), function(finding) {
    phs_finding(
      "error",
      sprintf("Dataset '%s': %s", name, finding$detail),
      name
    )
  })
}


# Read one declaration's rows for the gate, or return the condition that
# stopped the read. The origin is read directly rather than through the
# process store, because the gate must not leave what it read behind for
# an application to use unchecked. A gate call made in the same process
# as a running application would otherwise fill the store with rows that
# were never compared against their contract, and every later read would
# be served from there.
read_rows_for_gate <- function(declaration) {
  tryCatch(
    {
      rows <- if (identical(declaration$origin, "frame")) {
        declaration$source
      } else {
        read_origin(declaration)
      }
      if (!is.data.frame(rows)) {
        stop(
          sprintf("Dataset '%s' did not produce a data frame.", declaration$name),
          call. = FALSE
        )
      }
      rows
    },
    error = function(e) e
  )
}


# The counts, as notes. They fail nothing and are the readout half of the
# gate. They say plainly where an application has reached in the data
# layer.
summary_notes <- function(summary) {
  list(
    phs_finding("note", sprintf(
      "%d dataset(s) declared, %d carrying a contract.",
      summary$datasets, summary$with_contract
    )),
    phs_finding("note", sprintf(
      "%d data component(s), %d holding a declaration and %d holding data directly.",
      summary$data_components, summary$declared, summary$undeclared
    )),
    phs_finding("note", sprintf(
      "%d custom component(s), which the framework cannot describe.",
      summary$custom
    ))
  )
}


#' @export
print.phs_app_findings <- function(x, ...) {
  if (length(x) == 0L) {
    cat("phs_check_app(): nothing to report.\n")
    return(invisible(x))
  }
  severities <- vapply(x, `[[`, character(1), "severity")
  cat(sprintf(
    "phs_check_app(): %d error(s), %d warning(s), %d note(s).\n",
    sum(severities == "error"),
    sum(severities == "warning"),
    sum(severities == "note")
  ))
  for (level in rev(.phs_severities)) {
    for (finding in x[severities == level]) {
      cat(sprintf("  [%s] %s\n", level, finding$message))
    }
  }
  invisible(x)
}
