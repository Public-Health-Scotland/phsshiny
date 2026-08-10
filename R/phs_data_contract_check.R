# Comparing a dataset against its contract (see R/data_contract.R) is a
# pure operation - two objects in, a list of findings out. It does not
# read configuration, does not know about a running application, and
# does not decide what happens when the two disagree. That decision is
# what happens next, and it belongs to report_contract_mismatch() in
# R/utils_contract_policy.R instead, so this file can be reused anywhere
# a contract needs checking, with no framework attached.

#' Compare data against its contract
#'
#' @description
#' Compares a data frame against a \code{\link{phs_data_contract}()} and
#' reports every place the two disagree. The checks run in a fixed
#' order. First a column the contract names but the data does not have,
#' then a column the data has but the contract does not name (this is
#' how a contract's grain, the column or columns that together identify
#' one row, quietly changes without anyone updating the contract), then
#' the two sides naming the same columns but listing them in a
#' different order (this matters because the sidecar that
#' \code{\link{write_contract_metadata}()} generates from a contract
#' matches a data file's columns to its schema by position rather than
#' by name), then a column whose values are not the type the contract
#' states, a column marked \code{required} that holds a missing value,
#' and rows that share the same value in every column the contract's
#' grain names.
#'
#' Every problem is reported, rather than stopping at the first one
#' found, so a pipeline author sees the whole picture in a single run.
#' A pipeline author who wants a mismatch to stop the run, rather than
#' merely be reported, reads the findings back and stops when there are
#' any, as the \emph{Examples} section below shows.
#'
#' @param data A data frame to check.
#' @param contract A \code{\link{phs_data_contract}()} object to check
#'   \code{data} against.
#'
#' @return A list of findings, empty when \code{data} matches
#'   \code{contract}. Each finding is a list with three elements:
#'   \code{column} (the column, or columns, the finding is about),
#'   \code{problem} (a short code identifying the kind of mismatch), and
#'   \code{detail} (a sentence describing what was found).
#'
#' @examples
#' contract <- phs_data_contract(
#'   name    = "Admissions",
#'   columns = list(year = phs_data_column("integer", required = TRUE)),
#'   grain              = "year",
#'   lowest_geography   = "not_applicable",
#'   disclosure_control = phs_disclosure_control("not_required")
#' )
#' data <- data.frame(year = c(2023L, 2024L))
#'
#' # A pipeline author stops the run when the data does not match its
#' # contract, rather than letting the mismatch reach a reader unnoticed.
#' findings <- check_data_contract(data, contract)
#' if (length(findings) > 0) {
#'   stop(
#'     sprintf(
#'       "data does not match its contract (%d problem(s)): %s",
#'       length(findings),
#'       paste(vapply(findings, function(f) f$detail, character(1)),
#'             collapse = "; ")
#'     ),
#'     call. = FALSE
#'   )
#' }
#'
#' @family contracts
#' @export
check_data_contract <- function(data, contract) {
  validate_data_frame(data, "data")
  if (!inherits(contract, "phs_data_contract")) {
    stop(sprintf(
      "'contract' must be a phs_data_contract() object, not %s",
      class(contract)[1]
    ), call. = FALSE)
  }

  contract_columns <- names(contract$columns)
  data_columns <- names(data)
  findings <- list()

  # A column the contract names but the data does not have.
  missing_columns <- setdiff(contract_columns, data_columns)
  findings <- c(findings, lapply(missing_columns, function(col) {
    list(
      column = col, problem = "missing_column",
      detail = sprintf("the contract names column '%s' but the data does not have it", col)
    )
  }))

  # A column the data has but the contract does not name. This is how a
  # grain quietly changes, so it is reported rather than ignored.
  extra_columns <- setdiff(data_columns, contract_columns)
  findings <- c(findings, lapply(extra_columns, function(col) {
    list(
      column = col, problem = "unexpected_column",
      detail = sprintf("column '%s' is present in the data but the contract does not name it", col)
    )
  }))

  # The two column-name checks above compare the contract's and the
  # data's columns as sets, so a data frame with the right columns in
  # the wrong order reports nothing there even though the contract's
  # own column order is part of what it says (see write_data_contract()).
  # Checked only when the set of columns already matches exactly, since
  # a missing or unexpected column already explains why the two orders
  # differ, and reporting an order mismatch on top of that would repeat
  # the same fact under a second name. Reported once for the whole
  # check, since it is a single fact about the data's shape rather than
  # something specific to any one column.
  if (length(missing_columns) == 0L && length(extra_columns) == 0L &&
        !identical(contract_columns, data_columns)) {
    findings <- c(findings, list(list(
      column = NA_character_, problem = "column_order_mismatch",
      detail = paste(
        "the data's columns are the same as the contract's but in a",
        "different order, which matters because a sidecar generated",
        "from the contract matches a data file's columns to its schema",
        "by position"
      )
    )))
  }

  # Type and missing-value checks only make sense for a column both
  # sides agree exists.
  for (col in intersect(contract_columns, data_columns)) {
    column_spec <- contract$columns[[col]]
    values <- data[[col]]

    if (!column_type_matches(column_spec$type, values)) {
      findings <- c(findings, list(list(
        column = col, problem = "type_mismatch",
        detail = sprintf(
          "column '%s' must hold %s values, but holds %s",
          col, column_spec$type, class(values)[1]
        )
      )))
    }

    if (isTRUE(column_spec$required)) {
      missing_count <- sum(is_missing_value(values, column_spec$null))
      if (missing_count > 0L) {
        findings <- c(findings, list(list(
          column = col, problem = "missing_value",
          detail = sprintf(
            "column '%s' does not allow a missing value, but has %d",
            col, missing_count
          )
        )))
      }
    }
  }

  # A grain of "not_applicable" means no set of columns identifies a
  # row, so uniqueness is not checked at all. A grain naming a column
  # already reported as missing is skipped here too, since there is
  # nothing left to check a row's uniqueness against.
  if (!identical(contract$grain, "not_applicable") &&
        all(contract$grain %in% data_columns)) {
    grain_data <- data[contract$grain]
    duplicate_count <- sum(duplicated(grain_data))
    if (duplicate_count > 0L) {
      grain_label <- paste(contract$grain, collapse = ", ")
      findings <- c(findings, list(list(
        column = grain_label, problem = "duplicate_grain",
        detail = sprintf(
          "the grain column(s) %s do not identify one row each, with %d duplicate row(s) found",
          grain_label, duplicate_count
        )
      )))
    }
  }

  findings
}

# Whether every value in a data frame column is a valid example of the
# contract's declared type. A factor satisfies "string" because reading
# a comma separated values file commonly produces one, and the
# distinction does not change what the column means. A column of whole
# numbers satisfies "integer" whichever of R's two numeric storage
# types (integer or double) it is held in, because ordinary R
# operations such as totalling a column or summarising a group commonly
# hand back a double even when every value is whole, and a contract
# should not reject that output for a reason unrelated to what the
# values actually are.
column_type_matches <- function(type, values) {
  switch(
    type,
    integer  = column_is_whole_number(values),
    number   = is.numeric(values),
    string   = is.character(values) || is.factor(values),
    date     = inherits(values, "Date"),
    datetime = inherits(values, "POSIXct"),
    boolean  = is.logical(values),
    gYear    = column_is_gyear(values),
    FALSE
  )
}

# Whether every present (non-missing) value in a numeric column has no
# fractional part. A column holding no values at all, or none once the
# missing ones are set aside, counts as satisfying this. Whether a
# missing value is allowed at all is a separate question, answered by
# the contract's own "required" check rather than here.
#
# NaN is left to fall out with the missing values, alongside NA, rather
# than being flagged here as its own kind of problem. is_missing_value()
# (see R/data_contract.R) is the one place that decides what "missing"
# means for a column, and it already reads NaN as missing because R's
# own is.na() does. A reader relying on that single definition would
# not expect the type check to quietly disagree and treat a NaN as a
# present-but-wrong-shaped value instead. Inf and -Inf are not missing
# by that same definition, so they stay in `present` and are treated as
# what they are, a value with no whole-number meaning.
column_is_whole_number <- function(values) {
  if (!is.numeric(values)) {
    return(FALSE)
  }
  present <- values[!is.na(values)]
  all(is.finite(present) & present == floor(present))
}

# gYear is a single calendar year with no month or day attached. It is
# satisfied by a whole number, or by a four-character string of digits,
# because a year read from a spreadsheet commonly arrives as either.
column_is_gyear <- function(values) {
  if (is.numeric(values)) {
    return(column_is_whole_number(values))
  }
  if (is.character(values) || is.factor(values)) {
    present <- as.character(values)[!is.na(values)]
    return(all(grepl("^[0-9]{4}$", present)))
  }
  FALSE
}
