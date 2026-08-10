#' Write and read a contract as a file
#'
#' @description
#' A contract (see \code{\link{data_contracts}}) is only useful if the
#' side that produces a dataset and the side that reads it are looking
#' at the same description. Writing the contract to a file lets it
#' travel with the data. A pipeline writes it once, beside the file it
#' describes, and every reader loads that same file instead of each
#' side writing out its own idea of what the data looks like.
#'
#' \code{write_data_contract()} saves a contract as a YAML file (a
#' plain-text, human-readable format for structured data). The file
#' carries a \code{contract_version} field recording which version of
#' this file format was used to write it, so a reader can tell
#' straight away whether it understands the file in front of it.
#'
#' \code{read_data_contract()} loads a file written by
#' \code{write_data_contract()} and rebuilds it using the same
#' constructors documented at \code{\link{data_contracts}}. Rebuilding
#' through the constructors means their checks run again on whatever
#' was read, so a file that has been hand-edited into an invalid shape
#' is rejected on read, rather than causing a confusing failure
#' somewhere else later on.
#'
#' Writing the same contract twice always produces byte-identical
#' files. Fields are written in a fixed order, so that comparing two
#' versions of a contract in a code review shows only the changes that
#' were actually made. Columns keep the order they were supplied in,
#' rather than being sorted, because column order is itself part of
#' what a contract says. A later reader can match a data file's columns
#' to this contract's columns by position, not only by name.
#'
#' @param contract A \code{\link{phs_data_contract}()} object.
#' @param path Character. Where to write the file, for example
#'   \code{"admissions.contract.yml"}.
#'
#' @return \code{write_data_contract()} returns \code{path}, invisibly.
#'
#' @family contracts
#' @export
write_data_contract <- function(contract, path) {
  if (!inherits(contract, "phs_data_contract")) {
    stop(sprintf(
      "'contract' must be a phs_data_contract() object, not %s",
      class(contract)[1]
    ), call. = FALSE)
  }
  validate_string(path, "path")

  yaml::write_yaml(contract_to_yaml_list(contract), path)

  invisible(path)
}

#' @rdname write_data_contract
#' @return \code{read_data_contract()} returns the rebuilt
#'   \code{phs_data_contract} object.
#' @export
read_data_contract <- function(path) {
  validate_string(path, "path")

  if (!file.exists(path)) {
    stop(sprintf("Contract file not found: '%s'", path), call. = FALSE)
  }

  parsed <- tryCatch(
    yaml::read_yaml(path),
    error = function(e) {
      stop(sprintf(
        "'%s' could not be read as yaml: %s",
        path, conditionMessage(e)
      ), call. = FALSE)
    }
  )

  if (!is.list(parsed) || is.null(parsed$contract_version)) {
    stop(sprintf(
      "'%s' does not look like a contract file. It has no 'contract_version' field.",
      path
    ), call. = FALSE)
  }

  raw_version  <- parsed$contract_version
  file_version <- suppressWarnings(as.integer(raw_version))

  if (is.na(file_version)) {
    stop(sprintf(
      "'%s' has a contract_version of '%s', which is not a number.",
      path, raw_version
    ), call. = FALSE)
  }
  if (file_version < 1L) {
    stop(sprintf(
      "'%s' declares contract_version %d, which is not a valid version (the lowest is 1).",
      path, file_version
    ), call. = FALSE)
  }
  if (file_version > .phs_contract_file_version) {
    stop(sprintf(
      paste(
        "'%s' declares contract_version %d, which is newer than the",
        "highest version this package understands (%d). Upgrade phsshiny",
        "to read it."
      ),
      path, file_version, .phs_contract_file_version
    ), call. = FALSE)
  }

  check_no_blank_answers(parsed, path)

  contract_from_yaml_list(parsed, path)
}

# A required answer can be present in the file yet still be an empty
# string, when a draft (see draft_data_contract()) has not yet been
# filled in. Checked directly here, before the file is rebuilt into a
# contract, so the error names the answer that still needs filling in,
# rather than surfacing whatever the constructor happens to say about an
# empty string.
check_no_blank_answers <- function(parsed, path) {
  column_names <- names(parsed$columns)
  for (col_name in column_names) {
    column <- parsed$columns[[col_name]]
    col_type <- if (is.list(column)) column$type else NULL
    if (identical(col_type, "")) {
      stop(sprintf(
        paste(
          "'%s' is missing a type for column '%s'. A blank type means",
          "the column held no values, so its type could not be read",
          "from the data. State the type by hand, as one of \"integer\",",
          "\"number\", \"string\", \"date\", \"datetime\", \"boolean\" or",
          "\"gYear\"."
        ),
        path, col_name
      ), call. = FALSE)
    }
  }

  if (identical(parsed$lowest_geography, "")) {
    stop(sprintf(
      paste(
        "'%s' is missing an answer for 'lowest_geography'. State the",
        "finest geography this product may be shown at, or",
        "'not_applicable' if it has none."
      ),
      path
    ), call. = FALSE)
  }

  disclosure_status <- if (is.list(parsed$disclosure_control)) {
    parsed$disclosure_control$status
  } else {
    NULL
  }
  if (identical(disclosure_status, "")) {
    stop(sprintf(
      paste(
        "'%s' is missing an answer for 'disclosure_control'. State its",
        "status as 'applied', 'not_required' or 'not_applicable'."
      ),
      path
    ), call. = FALSE)
  }

  invisible(NULL)
}


# ==============================================================================
# Contract-beside-data lookup
# ==============================================================================

#' Find the contract file beside a data file
#'
#' @description
#' A contract can be found next to the data file it describes, by
#' replacing that file's extension with \code{.contract.yml}. Used by
#' data-loading code that wants to check a dataset against its contract
#' automatically, without the app author naming the contract file
#' explicitly.
#'
#' \code{source} is often not a file at all (a data frame already held
#' in memory, or a database connection), in which case there is no file
#' beside it to find. That is not treated as an error, since an
#' in-memory data source simply has nothing to look beside. Only a
#' length-one character path is considered.
#'
#' @param source The data source to look beside. Only a length-one
#'   character path is examined, anything else returns \code{NULL}.
#'
#' @return The contract's path, if a file exists there, otherwise
#'   \code{NULL}.
#'
#' @keywords internal
contract_path_for <- function(source) {
  if (!is.character(source) || length(source) != 1L || is.na(source)) {
    return(NULL)
  }

  candidate <- paste0(strip_extension(source), ".contract.yml")
  if (file.exists(candidate)) candidate else NULL
}

# Drops the last extension from a file path, e.g. "admissions.csv"
# becomes "admissions". Only the file's own name is examined, so a
# directory name that contains a dot is carried through rather than
# mistaken for part of the extension. A final segment with no 
# extension, or one whose only dot sits at the very start (a hidden
# file such as ".gitignore"), is returned unchanged.
strip_extension <- function(path) {
  directory <- dirname(path)
  file_name <- basename(path)

  stripped <- sub("\\.[^.]+$", "", file_name)
  if (!nzchar(stripped)) {
    stripped <- file_name
  }

  if (identical(directory, ".")) stripped else file.path(directory, stripped)
}


# ==============================================================================
# Contract file format
# ==============================================================================
# The highest contract_version this build of phsshiny can read. A
# contract is regenerated in full on every write, so there is no
# migration path to carry forward here, only a version check that
# stops an older reader from misreading a newer file.

.phs_contract_file_version <- 1L


# ==============================================================================
# Contract -> ordered list (for writing)
# ==============================================================================
# yaml::write_yaml() writes a named list in the order its names appear,
# so byte-identical output only requires building that list in a fixed
# order every time. A field is added with `out$field <- value`, which
# is left out of the list entirely when value is NULL, rather than
# with `out <- list(field = value, ...)`, which would keep a "field:
# ~" line for every optional field that was not supplied.

# A Date is stored internally as a number of days since 1970, and
# yaml::write_yaml() writes that raw number rather than a calendar
# date unless it is converted to text first.
yaml_scalar <- function(x) {
  if (inherits(x, "Date")) format(x) else x
}

column_to_yaml_list <- function(column) {
  out <- list(
    type     = column$type,
    required = column$required,
    null     = column$null
  )
  if (!is.null(column$description)) out$description <- column$description
  if (!is.null(column$lookup)) out$lookup <- column$lookup
  out
}

disclosure_to_yaml_list <- function(disclosure_control) {
  out <- list(status = disclosure_control$status)
  if (!is.null(disclosure_control$method)) out$method <- disclosure_control$method
  if (!is.null(disclosure_control$date)) {
    out$date <- yaml_scalar(disclosure_control$date)
  }
  out
}

accreditation_to_yaml_list <- function(accreditation) {
  out <- list(designation = accreditation$designation)
  if (!is.null(accreditation$issuer)) out$issuer <- accreditation$issuer
  if (!is.null(accreditation$date)) out$date <- yaml_scalar(accreditation$date)
  out
}

data_source_to_yaml_list <- function(source) {
  out <- list(
    value        = source$value,
    scheme       = source$scheme,
    contribution = source$contribution
  )
  if (!is.null(source$label)) out$label <- source$label
  if (!is.null(source$landing_page)) out$landing_page <- source$landing_page
  out
}

metadata_to_yaml_list <- function(metadata) {
  out <- list()
  for (field in .phs_data_metadata_fields) {
    if (!field %in% names(metadata)) next
    if (identical(field, "sources")) {
      out$sources <- lapply(metadata$sources, data_source_to_yaml_list)
    } else {
      out[[field]] <- yaml_scalar(metadata[[field]])
    }
  }
  out
}

contract_to_yaml_list <- function(contract) {
  # Columns are written in the order the contract holds them, not
  # sorted by name. write_contract_metadata() publishes a sidecar (a
  # companion file kept next to the data, describing its shape) in the
  # tabular metadata standard, and that standard matches a data file's
  # columns to a schema's columns by position. Reordering columns here
  # would make the sidecar describe a shape the data does not have.
  out <- list(
    contract_version = .phs_contract_file_version,
    name             = contract$name,
    columns          = lapply(contract$columns, column_to_yaml_list),
    grain            = contract$grain,
    lowest_geography = contract$lowest_geography,
    disclosure_control = disclosure_to_yaml_list(contract$disclosure_control)
  )
  if (!is.null(contract$metadata)) {
    out$metadata <- metadata_to_yaml_list(contract$metadata)
  }
  if (!is.null(contract$accreditation)) {
    out$accreditation <- accreditation_to_yaml_list(contract$accreditation)
  }
  if (!is.null(contract$conforms_to)) out$conforms_to <- contract$conforms_to
  if (!is.null(contract$legal_basis)) out$legal_basis <- contract$legal_basis
  out$version <- contract$version

  out
}


# ==============================================================================
# Parsed list -> contract (for reading)
# ==============================================================================
# Every helper here feeds its result back through the constructor it
# mirrors on the way out (phs_data_column(), phs_disclosure_control(),
# and so on), so the checks written once in R/data_contract.R run again
# on whatever was read from disk.

# Runs `expr` (a call to one of the constructors below) and, if it
# errors, re-raises with the contract file's path and, when `part`
# names one, which part of the file was being rebuilt. The
# constructor's own message is kept in full rather than replaced,
# since it is the half that actually says what was wrong, for example
# "'type' must be one of: ...". Someone holding a directory of
# contracts needs both which file and what about it.
with_contract_context <- function(expr, path, part = NULL) {
  tryCatch(
    expr,
    error = function(e) {
      where <- if (is.null(part)) "" else sprintf(" (%s)", part)
      stop(sprintf(
        "'%s' could not be read as a contract%s: %s",
        path, where, conditionMessage(e)
      ), call. = FALSE)
    }
  )
}

column_from_yaml_list <- function(column) {
  phs_data_column(
    type        = column$type,
    required    = isTRUE(column$required),
    null        = column$null %||% "",
    description = column$description,
    lookup      = column$lookup
  )
}

disclosure_from_yaml_list <- function(disclosure_control) {
  phs_disclosure_control(
    status = disclosure_control$status,
    method = disclosure_control$method,
    date   = disclosure_control$date
  )
}

accreditation_from_yaml_list <- function(accreditation) {
  phs_accreditation(
    designation = accreditation$designation,
    issuer      = accreditation$issuer,
    date        = accreditation$date
  )
}

data_source_from_yaml_list <- function(source) {
  phs_data_source(
    value        = source$value,
    scheme       = source$scheme,
    contribution = source$contribution,
    label        = source$label,
    landing_page = source$landing_page
  )
}

metadata_from_yaml_list <- function(metadata) {
  if (!is.null(metadata$sources)) {
    metadata$sources <- lapply(metadata$sources, data_source_from_yaml_list)
  }
  do.call(phs_data_metadata, metadata)
}

contract_from_yaml_list <- function(parsed, path) {
  # lapply() walks parsed$columns in the order the file holds them, so
  # the rebuilt contract's column order matches the file's, which in
  # turn matches the order the contract was originally given in. Each
  # column is rebuilt on its own so a bad one names itself rather than
  # the whole file.
  column_names <- names(parsed$columns)
  columns <- stats::setNames(
    lapply(column_names, function(nm) {
      with_contract_context(
        column_from_yaml_list(parsed$columns[[nm]]),
        path, sprintf("column '%s'", nm)
      )
    }),
    column_names
  )

  disclosure_control <- with_contract_context(
    disclosure_from_yaml_list(parsed$disclosure_control),
    path, "the disclosure control statement"
  )

  metadata <- if (!is.null(parsed$metadata)) {
    with_contract_context(
      metadata_from_yaml_list(parsed$metadata),
      path, "the metadata block"
    )
  } else {
    NULL
  }
  accreditation <- if (!is.null(parsed$accreditation)) {
    with_contract_context(
      accreditation_from_yaml_list(parsed$accreditation),
      path, "the accreditation block"
    )
  } else {
    NULL
  }

  with_contract_context(
    phs_data_contract(
      name               = parsed$name,
      columns            = columns,
      grain              = parsed$grain,
      lowest_geography   = parsed$lowest_geography,
      disclosure_control = disclosure_control,
      metadata           = metadata,
      accreditation      = accreditation,
      conforms_to        = parsed$conforms_to,
      legal_basis        = parsed$legal_basis,
      version            = parsed$version
    ),
    path
  )
}
