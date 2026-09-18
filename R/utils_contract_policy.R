# check_data_contract() (R/data_contract_check.R) only answers "does this
# match". What happens next - stay quiet, tell the developer, or stop the
# app - depends on configuration and on how far an application has
# adopted the contract layer, which is why that decision lives here
# instead of alongside the pure comparison.

# The levels contract_level() may return. Kept as a single vector so the
# resolver and its error message always list the same set.
.phs_contract_levels <- c("report", "block")

#' Resolve how strictly a contract mismatch is treated
#'
#' @description
#' Resolves the contract level from the option
#' \code{phsshiny.contract_level} (an explicit override for the current
#' session), and failing that from the configuration key
#' \code{data.contract_level}, which the package's own configuration file
#' always defines. An unrecognised value is refused rather than silently
#' treated as the default, since a level nobody recognises becoming the
#' default without saying so is the failure mode this function exists to
#' prevent.
#'
#' @param config List or \code{NULL}. Configuration to read
#'   \code{data.contract_level} from, forwarded to
#'   \code{\link{phs_config_get}()}. Default \code{NULL}, meaning the
#'   configuration currently in force. A configuration passed here has to
#'   define the key.
#'
#' @return Either \code{"report"} or \code{"block"}.
#' @keywords internal
contract_level <- function(config = NULL) {
  level <- getOption("phsshiny.contract_level", NULL)
  if (is.null(level)) {
    level <- phs_config_get("data.contract_level", config = config)
  }
  validate_choice(level, "level", .phs_contract_levels)
}

#' Act on the result of checking data against its contract
#'
#' @description
#' Runs \code{\link{check_data_contract}()} and then decides what to do
#' with what it finds.
#'
#' At the \code{"report"} level, a mismatch is told to the developer
#' through \code{dev_inform()} and the findings are returned so a page
#' can disclose them. Nothing stops. At the \code{"block"} level, a
#' mismatch raises an error listing what did not match and naming the
#' dataset it came from. Data that matches its contract returns an empty
#' list at either level.
#'
#' @param data A data frame to check.
#' @param contract A \code{\link{phs_data_contract}()} object.
#' @param source_label Character. A name for \code{data}, used in the
#'   developer diagnostic and in the error raised at the \code{"block"}
#'   level, so the message says which dataset the mismatch came from.
#' @param level Character. Either \code{"report"} or \code{"block"}. See
#'   \code{\link{contract_level}()}.
#'
#' @return The list of findings from \code{\link{check_data_contract}()},
#'   possibly empty.
#' @keywords internal
report_contract_mismatch <- function(data, contract, source_label, level) {
  validate_string(source_label, "source_label")
  level <- validate_choice(level, "level", .phs_contract_levels)

  findings <- check_data_contract(data, contract)
  if (length(findings) == 0L) {
    return(findings)
  }

  detail_lines <- vapply(findings, function(finding) finding$detail, character(1L))

  if (identical(level, "block")) {
    stop(
      sprintf(
        "'%s' does not match its contract:\n%s",
        source_label,
        paste(sprintf("- %s", detail_lines), collapse = "\n")
      ),
      call. = FALSE
    )
  }

  # msg is bound to a local variable and passed as the value dev_inform()
  # fills in ("{msg}"), rather than written directly into the message
  # text, because a column name or a file path inside detail_lines can
  # contain a curly brace, which dev_inform() would otherwise try to
  # fill in as a placeholder of its own (see dev_inform()'s own
  # documentation for why).
  # nolint next: object_usage_linter. Read by the "{msg}" template below.
  msg <- sprintf(
    "'%s' does not match its contract (%d problem(s)): %s",
    source_label, length(findings), paste(detail_lines, collapse = "; ")
  )
  # The id carries the dataset, because dev_inform() holds a message back
  # after its first appearance and one shared id would mean only the
  # first mismatching dataset in a process was ever reported.
  dev_inform("{msg}", .id = paste0("phs_contract_mismatch_", source_label))

  findings
}
