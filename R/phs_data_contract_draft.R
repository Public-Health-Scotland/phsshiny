# Drafting a contract (see R/data_contract.R) from a dataset that already
# exists reads only the data frame it is given, and comparing two
# contracts (below) reads only the two contract objects it is given.
# Neither loads shiny, bslib, htmltools, DT or plotly, and neither reads
# configuration or session state, so both can run anywhere a data frame
# or a contract can be built, before an application exists to hold them.

#' Draft a contract from a dataset that already exists
#'
#' @description
#' Writes a starting-point contract file (see \code{\link{data_contracts}})
#' for a dataset that already exists, so that describing a data product
#' does not mean writing every column by hand. Each column's type, and
#' whether it allows a missing value, is read straight from the data. A
#' grain (the column or columns that together identify one row) is
#' proposed by looking for the smallest set of columns with no duplicate
#' combination of values, up to a bound described in the "Proposing a
#' grain" section below. That proposal is written as a real answer, not
#' left blank, since it is often right and an author starting from a
#' guess that needs checking has less work than one starting from
#' nothing. It carries a comment above it saying it was inferred rather
#' than confirmed, so it gets checked against what one row of the
#' product actually represents rather than trusted outright.
#'
#' Two answers cannot be worked out from the data on its own, and are
#' left blank in the written file, each under a comment explaining what
#' it is for and what a valid answer looks like: the finest geography
#' the product may be shown at, and whether disclosure control has been
#' applied. Guessing either would look answered without having been
#' checked by anyone, which is worse than leaving it visibly blank.
#'
#' A column that has rows, every one of them missing, is left blank the
#' same way. R still has to store such a column as something, most
#' often logical, but that choice is an artefact of every value being
#' missing, not a fact about what the column is meant to hold, so it is
#' not written as a type. A column with no rows at all is not this
#' case. Nothing was inferred from values it does not have. Its
#' storage type was declared when the column was created, so that
#' declared type is written as normal. \code{\link{read_data_contract}()}
#' refuses a file with any of the three answers above still blank,
#' naming which one is missing, so a draft cannot be used as a real
#' contract until a person has filled them in.
#'
#' @section Proposing a grain:
#' A dataset with duplicate rows (two rows identical in every column) has
#' no grain, because no set of columns, however large, could tell those
#' rows apart. A dataset with no rows at all is written the same way,
#' since there is no row for any set of columns to identify. Both cases
#' are written as \code{"not_applicable"} directly, with no search.
#'
#' Otherwise every column together is already known to identify each
#' row, since there are no duplicate rows. Combinations of one, two, and
#' then three columns are checked in turn, stopping at the first
#' combination with no duplicates, so the smallest working set is
#' proposed rather than the largest. That search is only attempted for a
#' dataset with 12 columns or fewer, so a wide table never turns this
#' into a search across thousands of combinations. Beyond that width,
#' single columns are still checked on their own, and if none identifies
#' a row alone, every column together is proposed instead, which is
#' already known to work.
#'
#' @param data A data frame to draft a contract from.
#' @param path Character. Where to write the draft file, for example
#'   \code{"admissions.contract.yml"}.
#' @param name Character or \code{NULL}. The name of the data product.
#'   When \code{NULL} (the default), a name is derived from \code{path}.
#'   Its directory and file extensions are dropped, and underscores and
#'   hyphens become spaces.
#'
#' @return \code{path}, invisibly.
#'
#' @family contracts
#' @export
draft_data_contract <- function(data, path, name = NULL) {
  validate_data_frame(data, "data")
  validate_string(path, "path")
  validate_string(name, "name", allow_null = TRUE)

  if (length(names(data)) == 0L) {
    stop("'data' has no columns to draft a contract from", call. = FALSE)
  }

  if (is.null(name)) {
    name <- derive_contract_name(path)
  }

  column_names <- names(data)
  columns <- stats::setNames(
    lapply(column_names, function(col_name) {
      draft_data_column(data[[col_name]], col_name)
    }),
    column_names
  )

  grain <- propose_grain(data)

  out <- list(
    contract_version   = .phs_contract_file_version,
    name               = name,
    columns            = lapply(columns, column_to_yaml_list),
    grain              = grain,
    lowest_geography   = "",
    disclosure_control = list(status = ""),
    version            = 1L
  )

  yaml_text <- yaml::as.yaml(out)
  # "not_applicable" is a definite fact read straight off the data (a
  # duplicate row, or no rows at all), not a guess, so it is written with
  # no caveat comment above it. Every other grain came from the bounded
  # search described in the "Proposing a grain" section above, which can
  # settle on a column that is unique by chance, so that case gets the
  # comment.
  if (!identical(grain, "not_applicable")) {
    yaml_text <- sub(
      "\ngrain:",
      paste0("\n", .grain_prompt, "grain:"),
      yaml_text,
      fixed = TRUE
    )
  }
  yaml_text <- sub(
    "\nlowest_geography:",
    paste0("\n", .geography_prompt, "lowest_geography:"),
    yaml_text,
    fixed = TRUE
  )
  yaml_text <- sub(
    "\ndisclosure_control:",
    paste0("\n", .disclosure_control_prompt, "disclosure_control:"),
    yaml_text,
    fixed = TRUE
  )

  blank_type_columns <- column_names[
    vapply(columns, function(col) identical(col$type, ""), logical(1L))
  ]
  for (col_name in blank_type_columns) {
    yaml_text <- sub(
      sprintf("\n  %s:\n    type:", col_name),
      paste0("\n  ", col_name, ":\n", column_type_prompt(col_name), "    type:"),
      yaml_text,
      fixed = TRUE
    )
  }

  writeLines(yaml_text, path, sep = "")

  invisible(path)
}


# ==============================================================================
# Blank-answer prompts
# ==============================================================================
# Shown as comments directly above the field they explain, in the file
# itself, since that is where the person filling the answer in will be
# reading. Wrapped by hand at a width that reads comfortably in a text
# editor.

.grain_prompt <- paste0(
  "# This grain was inferred from the data, by finding the columns with\n",
  "# no repeated combination of values across the rows. A column can turn\n",
  "# up unique by chance in one extract rather than because it genuinely\n",
  "# identifies a row, so check this against what one row of the product\n",
  "# actually represents before relying on it.\n"
)

.geography_prompt <- paste0(
  "# The finest geography this product may be shown at, for example \"S08\"\n",
  "# for a health board, or a data zone code for the smallest geography\n",
  "# Scotland publishes. This is about how the product may be shown, not\n",
  "# which areas the data covers. Answer \"not_applicable\" if the product\n",
  "# has no geography.\n"
)

.disclosure_control_prompt <- paste0(
  "# Whether disclosure control (adjusting or withholding values so no\n",
  "# individual can be identified from published figures) has been\n",
  "# applied to this product. Set status to one of \"applied\",\n",
  "# \"not_required\" (the data needs no adjustment, for example because\n",
  "# it holds no small counts), or \"not_applicable\" (the product is not\n",
  "# the kind of output disclosure control applies to). When status is\n",
  "# \"applied\", also add a method line stating how it was done, for\n",
  "# example: method: rounding to 5\n"
)

# Shown above a column's type when every row of that column is missing
# (see draft_data_column() below), so nested four spaces to sit under
# that column's own entry rather than at the top level like the two
# prompts above. Names the column, since a dataset can have more than
# one column with nothing but missing values and each needs its own
# answer.
column_type_prompt <- function(column_name) {
  paste0(
    sprintf("    # Column '%s' held no values in this data, so its type\n", column_name),
    "    # could not be read from it. Set type to one of \"integer\",\n",
    "    # \"number\", \"string\", \"date\", \"datetime\", \"boolean\" or\n",
    "    # \"gYear\", matching what the column is meant to hold once it\n",
    "    # has values.\n"
  )
}


# ==============================================================================
# Column type inference
# ==============================================================================

# Maps one column's R type to the contract's own type vocabulary (see
# phs_data_column()'s `type` argument for the full list and what each one
# means). A Date and a POSIXct value are both stored internally as a
# number, and a factor is stored as an integer with a lookup table
# attached, so those three are checked by class before the plainer
# integer, double, character and logical checks below them.
#
# A column with at least one row, every one of them missing, is a case
# on its own, checked first. R still has to give such a column some
# storage type, most often logical, but that choice is an artefact of
# every value being missing, not a fact about what the column is meant
# to hold, so it is left blank rather than passed to phs_data_column()
# (which would refuse a blank type). The plain list built here matches
# the shape column_to_yaml_list() expects, without going through the
# constructor's own validation.
#
# A column with no rows at all does not take this path. `all(is.na(column))`
# also returns TRUE for a column with no rows, since there are no values
# left in it to disagree with the claim (a statement is called
# "vacuously true" when it holds only because there is nothing left to
# test it against), so `length(column)` is checked separately to rule
# that case out. Such a column falls through to r_type_to_contract_type()
# below and keeps the storage type it was declared with, which is a
# real fact about the column rather than something inferred from values
# it does not have.
draft_data_column <- function(column, column_name) {
  if (length(column) > 0L && all(is.na(column))) {
    return(list(type = "", required = FALSE, null = "",
                description = NULL, lookup = NULL))
  }

  type <- r_type_to_contract_type(column, column_name)

  # phs_data_column() is called below with no `null` argument, so the
  # column is about to be given the constructor's own default, "". A
  # column is only drafted as `required` when none of its values would
  # already be treated as missing under that default, using the same
  # rule check_data_contract() applies later, so a drafted contract
  # never fails its own check the moment it is read back. read.csv()
  # is a common source of this. A blank cell in a character column
  # arrives as "", not NA, so a column drafted from one holds no NA at
  # all but still has values that mean "missing".
  required <- !any(is_missing_value(column, ""))

  phs_data_column(type = type, required = required)
}

r_type_to_contract_type <- function(column, column_name) {
  if (inherits(column, "Date")) {
    return("date")
  }
  if (inherits(column, "POSIXct")) {
    return("datetime")
  }
  if (is.factor(column)) {
    return("string")
  }
  if (is.integer(column)) {
    return("integer")
  }
  if (is.double(column)) {
    return("number")
  }
  if (is.character(column)) {
    return("string")
  }
  if (is.logical(column)) {
    return("boolean")
  }

  stop(sprintf(
    paste(
      "column '%s' holds values of type '%s', which this drafter does",
      "not know how to describe. Describe it by hand instead."
    ),
    column_name, class(column)[1]
  ), call. = FALSE)
}


# ==============================================================================
# Grain proposal
# ==============================================================================
# See the "Proposing a grain" section of draft_data_contract()'s
# documentation for what this searches and why the search is bounded.

propose_grain <- function(data) {
  columns <- names(data)

  if (nrow(data) == 0L || anyDuplicated(data) > 0L) {
    return("not_applicable")
  }

  max_combo_size <- min(3L, length(columns))

  if (length(columns) <= 12L) {
    for (size in seq_len(max_combo_size)) {
      for (candidate in utils::combn(columns, size, simplify = FALSE)) {
        if (anyDuplicated(data[candidate]) == 0L) {
          return(candidate)
        }
      }
    }
  } else {
    for (column in columns) {
      if (anyDuplicated(data[column]) == 0L) {
        return(column)
      }
    }
  }

  # No small combination identifies a row on its own, but every column
  # together does, since there are no duplicate rows overall.
  columns
}


# ==============================================================================
# Name derivation
# ==============================================================================

derive_contract_name <- function(path) {
  base <- basename(path)
  base <- sub("\\..*$", "", base)
  gsub("[_-]+", " ", base)
}


# ==============================================================================
# Comparing two contracts
# ==============================================================================
# The Code of Practice for Statistics requires advance notice of a material
# change to a release, naming the removal of a variable as its example.
# Comparing an old contract against a new one finds what changed by reading
# both files, rather than asking a producer to describe the change by hand,
# so a change is never missed simply because nobody wrote it down.

#' Compare two versions of a contract
#'
#' @description
#' Compares an earlier \code{\link{phs_data_contract}()} against a later
#' one and reports every place the two describe the product differently.
#' Each change carries a short code naming what kind of change it is, the
#' column it is about (when it is about a column at all), and a severity,
#' so a caller can render the list for a person to read or filter it down
#' to only the changes that matter for a particular purpose.
#'
#' A column that has been renamed is reported as one column removed and
#' one column added, never as a rename. Nothing in either contract says
#' that the column that vanished and the column that appeared are the
#' same one under a new name, and guessing that they are would be exactly
#' the kind of assumption this comparison is meant to avoid making.
#'
#' @param old,new \code{\link{phs_data_contract}()} objects. \code{old} is
#'   the earlier version of the contract, \code{new} is the version it is
#'   compared against.
#'
#' @return A list of changes, empty when \code{old} and \code{new}
#'   describe the product identically. Each change is a list with three
#'   elements:
#'   \itemize{
#'     \item \code{change} - a short code naming the kind of change:
#'       \code{column_removed}, \code{column_added},
#'       \code{column_type_changed}, \code{column_required_changed},
#'       \code{column_description_changed}, \code{column_null_changed},
#'       \code{column_lookup_changed}, \code{column_order_changed},
#'       \code{grain_changed}, \code{lowest_geography_changed},
#'       \code{disclosure_control_changed}, \code{accreditation_changed},
#'       \code{conforms_to_changed}, \code{legal_basis_changed}, or
#'       \code{name_changed}.
#'     \item \code{column} - the name of the column the change is about,
#'       or \code{NA} when the change is not about a column at all (a
#'       change to the grain, the geography, the disclosure control
#'       statement, the accreditation, or the order columns are listed
#'       in).
#'     \item \code{severity} - \code{"breaking"} when a consumer relying
#'       on the old contract could be affected by the change, or
#'       \code{"informational"} when the change is worth knowing about
#'       but nothing a consumer relied on could have broken.
#'   }
#'
#' @section How severity is decided:
#' Removing a column, changing its type, or making a column that used to
#' allow a missing value refuse one, are all \code{"breaking"}. Existing
#' code reading the old contract could rely on exactly the thing that
#' changed. The same is true of a column's \code{null} markers (the
#' strings that count as a missing value) changing at all, in either
#' direction, since the same data file is then read as missing in
#' different places by the two contracts. Adding a column, relaxing a
#' column that used to refuse a missing value to now allow one, and
#' changing a column's description, are \code{"informational"}. Nothing
#' that worked under the old contract stops working under the new one.
#'
#' A changed grain (the column or columns that together identify one
#' row) is always \code{"breaking"}, since anything counting or joining
#' on the old grain is now counting or joining on the wrong thing.
#' Reordering the columns, with the set of columns otherwise unchanged,
#' is also always \code{"breaking"}. The sidecar file a contract can
#' produce for the tabular metadata standard (see
#' \code{\link{write_contract_metadata}()}) matches a data file's
#' columns to a schema's columns by position, so a reordered contract
#' describes the data file wrongly even though every column it names is
#' still there.
#'
#' A column's \code{lookup} (the fixed set of values it is allowed to
#' hold) losing a value is \code{"breaking"}, since a value a consumer
#' expected to see can no longer appear, and gaining one is
#' \code{"informational"}. The two can both be true at once, for example
#' when one value is replaced by another, and are then both reported.
#'
#' A changed \code{lowest_geography} (the finest geography the product
#' may be shown at) is \code{"breaking"} when the product may now be
#' shown at a finer geography than before, since that is more detail
#' than a consumer built against the old contract was expecting, and
#' \code{"informational"} when it moves to a coarser geography. Deciding
#' which direction a change moved needs an order over geography levels,
#' held in \code{.geography_levels} in this file, running from the whole
#' of Scotland down to the smallest area routinely published. A
#' \code{lowest_geography} value that is not one of those levels is
#' treated as unknown rather than guessed at, and a change involving it
#' is always reported as \code{"informational"}, since there is then no
#' way to tell which direction it moved.
#'
#' A changed \code{disclosure_control} statement (whether disclosure
#' control has been applied, and how) is always \code{"breaking"}, since
#' what a reader may do with the figures rests on that statement. A
#' changed \code{accreditation} (see \code{\link{phs_accreditation}()})
#' is judged by what a reader of the old contract could have relied on,
#' not by a fixed tier among the designations the regulator sets out.
#' Moving to a stronger claim, such as gaining independent review,
#' leaving a developmental state, or gaining a designation where there
#' was none, is \code{"informational"}. Moving to a weaker claim, or to
#' no designation at all, is \code{"breaking"}, since a specific claim
#' the old contract made no longer holds.
#'
#' A changed \code{conforms_to} (the standard or code of practice the
#' product claims to follow) or \code{legal_basis} (the power the
#' product is produced under) is always \code{"breaking"}, in either
#' direction, gaining, losing or swapping the value, since a reader of
#' the old contract relied on a specific claim that no longer holds. A
#' changed \code{name} is \code{"informational"}, since it is a label
#' rather than a claim about the data.
#'
#' @family contracts
#' @export
compare_data_contracts <- function(old, new) {
  if (!inherits(old, "phs_data_contract")) {
    stop(sprintf(
      "'old' must be a phs_data_contract() object, not %s",
      class(old)[1]
    ), call. = FALSE)
  }
  if (!inherits(new, "phs_data_contract")) {
    stop(sprintf(
      "'new' must be a phs_data_contract() object, not %s",
      class(new)[1]
    ), call. = FALSE)
  }

  old_columns <- names(old$columns)
  new_columns <- names(new$columns)
  changes <- list()

  # A column present only in the old contract, or only in the new one.
  # Applying both of these to a renamed column is what reports it as a
  # removal and an addition rather than as a rename. See this function's
  # own documentation for why that is deliberate.
  removed <- setdiff(old_columns, new_columns)
  changes <- c(changes, lapply(removed, function(col) {
    list(change = "column_removed", column = col, severity = "breaking")
  }))

  added <- setdiff(new_columns, old_columns)
  changes <- c(changes, lapply(added, function(col) {
    list(change = "column_added", column = col, severity = "informational")
  }))

  # A pure reorder is only reported when the two contracts name exactly
  # the same set of columns. A removal or an addition already changes
  # the position of whatever is left, and that is already explained by
  # the column_removed or column_added entry above, so reporting a
  # reorder as well would repeat the same fact under a second name.
  if (length(removed) == 0L && length(added) == 0L &&
        !identical(old_columns, new_columns)) {
    changes <- c(changes, list(list(
      change = "column_order_changed", column = NA_character_,
      severity = "breaking"
    )))
  }

  # Every other kind of column change only makes sense for a column both
  # versions have, under the same name.
  for (col in intersect(old_columns, new_columns)) {
    old_col <- old$columns[[col]]
    new_col <- new$columns[[col]]

    if (!identical(old_col$type, new_col$type)) {
      changes <- c(changes, list(list(
        change = "column_type_changed", column = col, severity = "breaking"
      )))
    }

    if (!identical(old_col$required, new_col$required)) {
      # Going from optional to required is breaking. A missing value that
      # used to be accepted is now refused. Going the other way is not,
      # since nothing that was accepted before stops being accepted.
      severity <- if (isTRUE(new_col$required) && !isTRUE(old_col$required)) {
        "breaking"
      } else {
        "informational"
      }
      changes <- c(changes, list(list(
        change = "column_required_changed", column = col, severity = severity
      )))
    }

    if (!identical(old_col$description, new_col$description)) {
      changes <- c(changes, list(list(
        change = "column_description_changed", column = col,
        severity = "informational"
      )))
    }

    if (!setequal(old_col$null, new_col$null)) {
      # A difference in which strings count as missing, not in whether a
      # missing value is allowed at all (required already covers that).
      # The same data file is read differently by the two contracts
      # wherever one of those strings appears.
      changes <- c(changes, list(list(
        change = "column_null_changed", column = col, severity = "breaking"
      )))
    }

    changes <- c(changes, column_lookup_changes(col, old_col$lookup, new_col$lookup))
  }

  if (!identical(old$grain, new$grain)) {
    changes <- c(changes, list(list(
      change = "grain_changed", column = NA_character_, severity = "breaking"
    )))
  }

  if (!identical(old$lowest_geography, new$lowest_geography)) {
    changes <- c(changes, list(list(
      change   = "lowest_geography_changed",
      column   = NA_character_,
      severity = geography_change_severity(
        old$lowest_geography, new$lowest_geography
      )
    )))
  }

  # Compared as whole objects rather than field by field, since status,
  # method and date together are everything a phs_disclosure_control()
  # holds, so any difference between the two is already a difference in
  # one of those three.
  if (!identical(old$disclosure_control, new$disclosure_control)) {
    changes <- c(changes, list(list(
      change = "disclosure_control_changed", column = NA_character_,
      severity = "breaking"
    )))
  }

  # Only the designation is compared, not who conferred it or when, since
  # the designation is the claim a reader of the contract actually relies
  # on. issuer and date changing on their own, with the designation the
  # same, is administrative detail this comparison does not report.
  old_designation <- if (is.null(old$accreditation)) NULL else old$accreditation$designation
  new_designation <- if (is.null(new$accreditation)) NULL else new$accreditation$designation
  if (!identical(old_designation, new_designation)) {
    changes <- c(changes, list(list(
      change = "accreditation_changed", column = NA_character_,
      severity = accreditation_change_severity(old_designation, new_designation)
    )))
  }

  # conforms_to and legal_basis are each compared as a whole value, so
  # gaining one (NULL to a vector), losing one (a vector to NULL), and
  # swapping one vector for a different one are all caught by the same
  # check. Both are breaking in every direction, since either one names a
  # specific claim (a standard followed, a power relied on) that a reader
  # of the old contract took as still holding.
  if (!identical(old$conforms_to, new$conforms_to)) {
    changes <- c(changes, list(list(
      change = "conforms_to_changed", column = NA_character_, severity = "breaking"
    )))
  }

  if (!identical(old$legal_basis, new$legal_basis)) {
    changes <- c(changes, list(list(
      change = "legal_basis_changed", column = NA_character_, severity = "breaking"
    )))
  }

  # A contract's own name is a label rather than a claim about the data,
  # so a change to it is reported for visibility without being breaking.
  if (!identical(old$name, new$name)) {
    changes <- c(changes, list(list(
      change = "name_changed", column = NA_character_, severity = "informational"
    )))
  }

  changes
}

# The order Scottish public-sector geography levels nest in, held as a
# single vector from coarsest (the whole of Scotland) to finest (a data
# zone, the smallest area Scotland routinely publishes at), so the order
# used to decide a lowest_geography change's severity lives in one place
# rather than being reconstructed at each call site. Each entry is the
# three-character type prefix a National Records of Scotland geography
# code of that kind always starts with, for example a health board code
# such as "S08000015" always starts "S08" - the same convention this
# package's own examples use for phs_data_contract()'s lowest_geography
# argument. A council area nests inside exactly one health board, and an
# intermediate zone is built by grouping whole data zones inside exactly
# one council area, so each level here genuinely contains the ones after
# it. Levels this package's documentation does not already rely on, such
# as a health and social care partnership or a locality, are left out
# rather than guessed at. See geography_change_severity()'s handling of a
# value not on this list.
.geography_levels <- c("S92", "S08", "S12", "S02", "S01")

# Decides whether a lowest_geography change moved to a finer geography
# (breaking, since a consumer built against the coarser, old contract was
# not expecting the extra detail) or a coarser one (informational, since
# nothing the old contract promised stopped being true). Only defined for
# two values both present in .geography_levels. Either value falling
# outside that list means the direction of the change cannot be read off
# the order at all, so it is reported as informational rather than
# guessed.
geography_change_severity <- function(old_geography, new_geography) {
  old_rank <- match(old_geography, .geography_levels)
  new_rank <- match(new_geography, .geography_levels)

  if (is.na(old_rank) || is.na(new_rank)) {
    return("informational")
  }

  if (new_rank > old_rank) "breaking" else "informational"
}

# The change entries produced by one column's lookup (the fixed set of
# values it is allowed to hold, or NULL when there is no such set)
# differing between the two contracts. Returned as a list rather than a
# single entry, because a lookup can both lose and gain a value at the
# same time, for example dropping "Unknown" while adding "Not stated",
# and each direction carries a different severity that a single entry
# could not hold on its own.
column_lookup_changes <- function(col, old_lookup, new_lookup) {
  if (is.null(old_lookup) && is.null(new_lookup)) {
    return(list())
  }

  # NULL means every value is allowed, so it is not itself a set to
  # compare value by value against a fixed list. Replacing it with a
  # fixed list removes every value that list does not name, which is a
  # loss even though no single value can be pointed to as the one that
  # was dropped. Dropping a fixed list back to NULL is the reverse.
  # Nothing that was allowed before stops being allowed.
  if (is.null(old_lookup) && !is.null(new_lookup)) {
    return(list(list(
      change = "column_lookup_changed", column = col, severity = "breaking"
    )))
  }
  if (!is.null(old_lookup) && is.null(new_lookup)) {
    return(list(list(
      change = "column_lookup_changed", column = col, severity = "informational"
    )))
  }

  lost   <- setdiff(old_lookup, new_lookup)
  gained <- setdiff(new_lookup, old_lookup)

  entries <- list()
  if (length(lost) > 0L) {
    entries <- c(entries, list(list(
      change = "column_lookup_changed", column = col, severity = "breaking"
    )))
  }
  if (length(gained) > 0L) {
    entries <- c(entries, list(list(
      change = "column_lookup_changed", column = col, severity = "informational"
    )))
  }
  entries
}

# Not a ranking of statistical status. phs_accreditation()'s own
# documentation is explicit that the regulator sets out the
# designations of official statistics. This vector exists only so 
# accreditation_change_severity() has a fixed order to read a direction 
# from when a designation changes. A product with no phs_accreditation() 
# at all (an accreditation of NULL) is placed below all others, in 
# accreditation_rank() below, since it makes no claim at all.
.accreditation_levels <- c(
  "not_official_statistics", "official_statistics_in_development",
  "official_statistics", "accredited_official_statistics"
)

# NULL is not one of the four designations .accreditation_levels holds,
# so it is ranked directly here rather than through match() against that
# vector, at position 0, one below the weakest named designation.
accreditation_rank <- function(designation) {
  if (is.null(designation)) {
    return(0L)
  }
  match(designation, .accreditation_levels)
}

# Decides whether an accreditation change is a gain (informational,
# nothing a reader relied on has gone) or a loss or a downgrade
# (breaking, a claim a reader relied on is no longer true), by comparing
# the two designations' rank in .accreditation_levels. Every designation
# phs_accreditation() accepts is one of the fixed values in that vector,
# so unlike geography there is no unknown value to guard against here.
accreditation_change_severity <- function(old_designation, new_designation) {
  old_rank <- accreditation_rank(old_designation)
  new_rank <- accreditation_rank(new_designation)

  if (new_rank > old_rank) "informational" else "breaking"
}
