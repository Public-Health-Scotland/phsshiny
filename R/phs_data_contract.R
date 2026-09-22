#' Data contracts
#'
#' @description
#' A contract describes a data product without holding any of its data.
#' It states what the columns are, what one row of the data represents
#' (its grain), the finest geography (the smallest area, such as a health
#' board or a data zone) the product may be shown at, and whether
#' disclosure control (adjusting or withholding values so no individual
#' can be identified from published figures) has been applied. Because a
#' contract holds no data, it can be written where the data is produced
#' and read wherever the data is used, before either side has seen the
#' actual dataset.
#'
#' @section The constructors:
#' \itemize{
#'   \item \code{\link{phs_data_contract}()} - the contract itself, a
#'     name, its columns, its grain, its geography level, and its
#'     disclosure control statement.
#'   \item \code{\link{phs_data_column}()} - one column, its type,
#'     whether a missing value is allowed, and an optional description.
#'   \item \code{\link{phs_disclosure_control}()} - the disclosure
#'     control statement carried by a contract.
#'   \item \code{\link{phs_data_source}()} - one source that contributed
#'     to the product, recorded as a code and the register it belongs to.
#'   \item \code{\link{phs_accreditation}()} - the official statistics
#'     designation a product carries, and who conferred it.
#'   \item \code{\link{phs_data_metadata}()} - an optional descriptive
#'     record for the product. Most of its field names follow
#'     established data-catalogue standards, and a further eleven
#'     describe quality concepts drawn from the Public Health Scotland
#'     open data standards, named here in this package's own words.
#' }
#'
#' @name data_contracts
#' @keywords internal
NULL


# ==============================================================================
# phs_data_column
# ==============================================================================

# The types a column may declare. Kept as a single vector so the
# constructor and its error message always list the same set.
.phs_data_column_types <- c(
  "integer", "number", "string", "date", "datetime", "boolean", "gYear"
)

#' Describe one column of a data product
#'
#' @description
#' Describes a single column, stating what kind of value it holds,
#' whether a missing value is allowed, and what it means. Used inside
#' the \code{columns} argument of \code{\link{phs_data_contract}()}.
#'
#' \code{required} and \code{null} use the same names as the W3C's
#' Metadata Vocabulary for Tabular Data
#' (\url{https://www.w3.org/TR/tabular-metadata/}), a published standard
#' for describing the columns of a data file. \code{type} does not. The
#' standard's own property for a column's kind of value is called
#' \code{datatype}, not \code{type}. The values \code{type} accepts are
#' still the standard's own datatype names (see the \code{type} argument
#' below), and \code{\link{write_contract_metadata}()} writes them under
#' the standard's own \code{datatype} property when it generates a file to
#' that standard.
#'
#' @param type Character. One of \code{"integer"}, \code{"number"},
#'   \code{"string"}, \code{"date"}, \code{"datetime"}, \code{"boolean"},
#'   \code{"gYear"}. Use \code{"date"} for a calendar date with no time of
#'   day attached, such as a date of birth or a reporting period. Use
#'   \code{"datetime"} for a date and time recorded together, such as the
#'   exact moment an event was logged. Use \code{"gYear"} for a single
#'   calendar year on its own with no month or day attached, such as
#'   \code{2023}. A financial year label such as \code{"2023/24"} is not
#'   a single calendar year, so it belongs in a \code{"string"} column
#'   instead. The name \code{gYear} is not this package's invention, but
#'   XML Schema's (the W3C standard for describing a document's
#'   structure) own datatype name for a year on its own, which the
#'   tabular metadata standard adopts as one of its own datatype names.
#' @param required Logical. Whether a missing value is refused for this
#'   column. Default \code{FALSE}, meaning a missing value is allowed.
#'   Matches the standard's \code{required} property, which reads the
#'   same way round. A column permits a missing value unless it is
#'   explicitly marked required.
#' @param null Character vector. The strings that count as missing in
#'   this column, for example \code{c("", "NA", "Not known")} when a
#'   real extract carries more than one marker for a missing value.
#'   Default \code{""}, the empty string. Matches the standard's
#'   \code{null} property.
#' @param description Character or \code{NULL}. A short explanation of
#'   what the column holds. Default \code{NULL}.
#' @param lookup A vector of the values the column is allowed to hold, or
#'   \code{NULL} when there is no fixed set of allowed values. Default
#'   \code{NULL}.
#'
#' @return An object of class \code{phs_data_column}.
#'
#' @family contracts
#' @export
phs_data_column <- function(type, required = FALSE, null = "",
                            description = NULL, lookup = NULL) {
  type <- validate_choice(type, "type", .phs_data_column_types)
  validate_logical(required, "required")

  if (!is.character(null)) {
    stop(sprintf(
      "'null' must be a character vector of the strings that count as missing, not %s",
      class(null)[1]
    ), call. = FALSE)
  }
  if (anyNA(null)) {
    stop("'null' must not contain NA entries", call. = FALSE)
  }

  validate_string(description, "description", allow_null = TRUE)

  if (!is.null(lookup) && !(is.atomic(lookup) && length(lookup) > 0L)) {
    stop(sprintf(
      "'lookup' must be a non-empty vector of allowed values, or NULL, not %s",
      class(lookup)[1]
    ), call. = FALSE)
  }

  structure(
    list(
      type        = type,
      required    = isTRUE(required),
      null        = null,
      description = description,
      lookup      = lookup
    ),
    class = "phs_data_column"
  )
}

# A value counts as missing when it is NA, or when it matches one of the
# strings a column's `null` lists as also meaning missing, for example
# "" or "Not known" alongside a true NA. This is the one place that
# decides what "missing" means for a column, used both when checking a
# dataset against its contract (R/data_contract_check.R) and when
# drafting a contract from one (R/data_contract_draft.R), so the two
# agree on the answer.
is_missing_value <- function(values, null_strings) {
  text <- as.character(values)
  is.na(values) | (!is.na(text) & text %in% null_strings)
}


# ==============================================================================
# phs_disclosure_control
# ==============================================================================

#' Describe the disclosure control applied to a data product
#'
#' @description
#' States whether disclosure control (adjusting or withholding values so
#' no individual can be identified from published figures) has been
#' applied to a data product. Carried by \code{\link{phs_data_contract}()},
#' where it is a required argument, so that a product with no stated
#' answer is visibly missing one rather than silently assumed to be safe.
#'
#' This records what was done to these particular figures. The
#' organisation's disclosure control policy, the rule that decides when
#' control is needed and how it is carried out, is the same across every
#' product and belongs in configuration rather than here. Repeating that
#' policy on each contract is how several slightly different statements
#' of the same rule come about.
#'
#' @param status Character. One of \code{"applied"} (disclosure control
#'   has been applied), \code{"not_required"} (the data does not need
#'   disclosure control, for example because it holds no small counts),
#'   or \code{"not_applicable"} (the product is not the kind of output
#'   disclosure control would apply to).
#' @param method Character or \code{NULL}. How disclosure control was
#'   applied, for example \code{"rounding to 5"} or \code{"suppression"}.
#'   Required when \code{status} is \code{"applied"}, because a claim
#'   that disclosure control was applied cannot be checked by anyone
#'   reading the contract unless it also says how. Default \code{NULL}.
#' @param date Date, character, or \code{NULL}. The date disclosure
#'   control was applied or reviewed. Default \code{NULL}.
#'
#' @return An object of class \code{phs_disclosure_control}.
#'
#' @family contracts
#' @export
phs_disclosure_control <- function(status, method = NULL, date = NULL) {
  status <- validate_choice(
    status, "status",
    c("applied", "not_required", "not_applicable")
  )
  validate_string(method, "method", allow_null = TRUE)
  if (!is.null(date)) {
    date <- validate_date(date, "date")
  }

  if (identical(status, "applied") && is.null(method)) {
    stop(
      "'method' is required when 'status' is \"applied\". ",
      "Saying disclosure control was applied without saying how it was ",
      "done cannot be checked by anyone reading the contract.",
      call. = FALSE
    )
  }

  structure(
    list(status = status, method = method, date = date),
    class = "phs_disclosure_control"
  )
}


# ==============================================================================
# phs_data_source
# ==============================================================================

#' Record one source that contributed to a data product
#'
#' @description
#' Describes one source feeding into a data product, for example a
#' national dataset supplying the subject records, or a lookup used to
#' join a code to a label. Used inside the \code{sources} field of
#' \code{\link{phs_data_metadata}()}.
#'
#' A source is recorded as a code together with the register it belongs
#' to, rather than the code on its own, because a code without knowing
#' which register issued it cannot be resolved to what it means, and
#' cannot be safely compared against a code from a different register
#' that happens to look the same.
#'
#' @param value Character. The source's code exactly as given, for
#'   example \code{"SMR01"}. Stored without trimming, case folding
#'   (changing the letters' case, for example to make two codes compare
#'   equal regardless of how each was typed), or padding, because
#'   normalising it destroys information that cannot be recovered
#'   later.
#' @param scheme Character. The register or code list that \code{value}
#'   belongs to, for example \code{"phs.ndc"} for a Public Health
#'   Scotland National Data Catalogue code. Required, because a code
#'   without its register cannot be resolved or compared later.
#' @param contribution Character. What part this source played in the
#'   product. One of \code{"subject"} (the publication is about this
#'   source's own records), \code{"linkage"} (record-level joining of
#'   person data from this source into the product), or \code{"lookup"}
#'   (this source supplies a label for a code, rather than any records of
#'   its own).
#' @param label Character or \code{NULL}. A human-readable name for the
#'   source, for example \code{"General acute inpatient and day case"}.
#'   Default \code{NULL}.
#' @param landing_page Character or \code{NULL}. A web address with more
#'   information about the source itself. Default \code{NULL}.
#'
#' @return An object of class \code{phs_data_source}.
#'
#' @seealso This function records a contract's upstream provenance, the
#'   collection a data product was built from. Where an application
#'   reads its rows from is \code{\link{phs_data}()}.
#'
#' @family contracts
#' @export
phs_data_source <- function(value, scheme, contribution,
                            label = NULL, landing_page = NULL) {
  validate_string(value, "value")
  validate_string(scheme, "scheme")
  contribution <- validate_choice(
    contribution, "contribution",
    c("subject", "linkage", "lookup")
  )
  validate_string(label, "label", allow_null = TRUE)
  validate_string(landing_page, "landing_page", allow_null = TRUE)

  structure(
    list(
      value        = value,
      scheme       = scheme,
      contribution = contribution,
      label        = label,
      landing_page = landing_page
    ),
    class = "phs_data_source"
  )
}


# ==============================================================================
# phs_accreditation
# ==============================================================================

# The four values phs_accreditation() accepts. Three are the official
# statistics designations set out by the Office for Statistics
# Regulation, the fourth records the absence of a designation. Kept as a
# single vector so the constructor and its error message always list the
# same set.
.phs_accreditation_values <- c(
  "accredited_official_statistics", "official_statistics",
  "official_statistics_in_development", "not_official_statistics"
)

#' Record the designation of a data product
#'
#' @description
#' States which designation a data product carries, and the issuer.
#' Carried by \code{\link{phs_data_contract}()}.
#'
#' The active designations supported are those set out by the UK Statistics
#' Authority's Office for Statistics Regulation in the Code of Practice
#' for Statistics (\url{https://code.statisticsauthority.gov.uk/the-code/}).
#' Official statistics is the umbrella category the Code describes, and
#' accredited official statistics and official statistics in development
#' are both subsets of it. The fourth value, \code{"not_official_statistics"},
#' is not a designation from the Code, but a specific note that it's absent.
#'
#' @param designation Character. One of
#'   \code{"accredited_official_statistics"} (a subset of official
#'   statistics, independently reviewed and confirmed against the Code of
#'   Practice for Statistics, formerly called National Statistics),
#'   \code{"official_statistics"}, \code{"official_statistics_in_development"}
#'   (a subset of official statistics still being tested with users,
#'   formerly called experimental statistics), or
#'   \code{"not_official_statistics"} (the product carries none of the
#'   other three designations).
#' @param issuer Character or \code{NULL}. The body that conferred the
#'   designation, for example \code{"Office for Statistics Regulation"}.
#'   Default \code{NULL}.
#' @param date Date, character, or \code{NULL}. The date the designation
#'   was conferred or last reviewed. Default \code{NULL}.
#'
#' @return An object of class \code{phs_accreditation}.
#'
#' @family contracts
#' @export
phs_accreditation <- function(designation, issuer = NULL, date = NULL) {
  designation <- validate_choice(
    designation, "designation", .phs_accreditation_values
  )
  validate_string(issuer, "issuer", allow_null = TRUE)
  if (!is.null(date)) {
    date <- validate_date(date, "date")
  }

  structure(
    list(designation = designation, issuer = issuer, date = date),
    class = "phs_accreditation"
  )
}


# ==============================================================================
# phs_data_metadata
# ==============================================================================

# The field names published in the Public Health Scotland open data
# standards. Kept as a single vector so the constructor and its error
# message always list the same set.
.phs_data_metadata_fields <- c(
  "title", "description", "identifier", "landing_page", "contact",
  "licence", "version", "created", "sources",
  "frequency", "coverage", "timeliness", "completeness",
  "accuracy", "continuity", "concepts", "disclosure",
  "revision_statement", "statistics_designation", "relevance"
)

#' Describe a data product using the Public Health Scotland metadata fields
#'
#' @description
#' An optional descriptive record for a data product, carried by
#' \code{\link{phs_data_contract}()}. Only accepts the field names below,
#' so the same words are used in the app, in the data catalogue, and in
#' the written contract.
#'
#' \code{title}, \code{description}, \code{identifier}, \code{landing_page},
#' \code{contact}, \code{licence}, \code{version} and \code{created} are the
#' general fields any data catalogue uses to describe a dataset. They
#' follow the Dublin Core Metadata Terms
#' (\url{https://www.dublincore.org/specifications/dublin-core/dcmi-terms/})
#' and the W3C Data Catalog Vocabulary
#' (\url{https://www.w3.org/TR/vocab-dcat/}), though not always under the
#' identical name. \code{contact} matches the Data Catalog Vocabulary's
#' \code{contactPoint}, and \code{licence} matches the Dublin Core term
#' \code{license}, spelled here the way Public Health Scotland spells it.
#'
#' The other eleven fields are quality statements specific to Public
#' Health Scotland's own publications. The concepts they cover are drawn
#' from section 5, "Metadata", of the Open Data Standards for Public
#' Health Scotland and the Scottish Health and Social Care Open Data
#' Platform, version 1.0, 23 August 2021
#' (\url{https://www.opendata.nhs.scot/uploads/admin/PHS-Open-Data-Standards-Version-1.0.pdf}).
#' That section is a plain-English table of labels, such as "Frequency"
#' and "Continuity of data", with no field names of its own, so the
#' eleven names used here are this package's own choice rather than a
#' name the standard itself defines. Two of the eleven also match an
#' established general term. \code{frequency} corresponds to
#' \code{dcterms:accrualPeriodicity} and \code{coverage} to
#' \code{dcterms:coverage}. The other nine are statistical quality
#' concepts with no equivalent term in schema.org, Dublin Core or DCAT.
#' Where a row's own label is long, such as "Time frame of data and
#' timeliness" or "Relevance and key uses of the statistics", the name
#' chosen here keeps only its core word rather than reproducing the
#' label in full.
#'
#' @param ... Named fields. Every name must be one of \code{title} (a
#'   short, descriptive title for the product), \code{description} (a
#'   longer explanation of what the product covers), \code{identifier} (a
#'   stable code identifying the product), \code{landing_page} (a web
#'   address with more information about the product), \code{contact}
#'   (how to reach whoever maintains the product), \code{licence} (the
#'   terms the product is released under), \code{version} (the version of
#'   this descriptive record), \code{created} (the date the product was
#'   first published), \code{sources} (a list of
#'   \code{\link{phs_data_source}()} objects, the sources that
#'   contributed to the product), and the quality statements
#'   \code{frequency} (how often the product is released),
#'   \code{coverage} (the spatial or time period the product covers),
#'   \code{timeliness} (the gap between the data being collected and
#'   published), \code{completeness} (limitations affecting how
#'   complete the product is), \code{accuracy} (limitations affecting
#'   how accurate the product is), \code{continuity} (changes that
#'   affect comparing the product over time), \code{concepts} (terms
#'   and definitions a reader needs to interpret the product),
#'   \code{disclosure} (the disclosure control methods applied),
#'   \code{revision_statement} (whether and how the product is
#'   revised after first publication), \code{statistics_designation}
#'   (the product's official statistics status in plain words), and
#'   \code{relevance} (what the product is used for). None are
#'   required, supply only the fields that apply to this product.
#'
#' @return An object of class \code{phs_data_metadata}.
#'
#' @family contracts
#' @export
phs_data_metadata <- function(...) {
  fields <- list(...)
  field_names <- names(fields)

  if (length(fields) > 0L && (is.null(field_names) || any(!nzchar(field_names)))) {
    unnamed_at <- if (is.null(field_names)) {
      seq_along(fields)
    } else {
      which(!nzchar(field_names))
    }
    bad_pos <- unnamed_at[1L]
    stop(sprintf(
      "phs_data_metadata() arguments must all be named. Argument %d is unnamed, and is %s.",
      bad_pos, class(fields[[bad_pos]])[1]
    ), call. = FALSE)
  }

  unknown <- setdiff(field_names, .phs_data_metadata_fields)
  if (length(unknown) > 0L) {
    stop(sprintf(
      "phs_data_metadata() does not recognise: %s. Accepted fields are: %s",
      paste(sprintf("'%s'", unknown), collapse = ", "),
      paste(sprintf("'%s'", .phs_data_metadata_fields), collapse = ", ")
    ), call. = FALSE)
  }

  if ("sources" %in% field_names) {
    sources <- fields[["sources"]]
    if (!is.list(sources)) {
      stop(sprintf(
        "'sources' must be a list of phs_data_source() objects, not %s",
        class(sources)[1]
      ), call. = FALSE)
    }
    not_sources <- !vapply(sources, inherits, logical(1L), "phs_data_source")
    if (any(not_sources)) {
      bad_element <- which(not_sources)[1L]
      stop(sprintf(
        "'sources' must contain only phs_data_source() objects. Element %d is %s.",
        bad_element, class(sources[[bad_element]])[1]
      ), call. = FALSE)
    }
  }

  structure(fields, class = "phs_data_metadata")
}


# ==============================================================================
# phs_data_contract
# ==============================================================================

# The tabular metadata standard (see phs_data_column()'s own
# documentation) restricts a column's `name` property to RFC 6570
# variable-name syntax: letters, digits, underscore, or a
# percent-encoded byte, with no spaces, and the name must not begin
# with an underscore. Checked here, in the constructor, rather than
# where a contract is emitted to that standard, so a name a conformant
# tool would reject is caught where the contract is written, not where
# it is published.
validate_contract_column_name <- function(name) {
  if (grepl("^_", name)) {
    stop(sprintf(
      paste(
        "column name '%s' is not allowed. The tabular metadata standard",
        "does not permit a column name to begin with an underscore."
      ),
      name
    ), call. = FALSE)
  }
  if (!grepl("^(?:[A-Za-z0-9_]|%[0-9A-Fa-f]{2})+$", name, perl = TRUE)) {
    stop(sprintf(
      paste(
        "column name '%s' is not allowed. The tabular metadata standard",
        "only permits letters, digits, underscores and percent-encoded",
        "characters in a column name, with no spaces."
      ),
      name
    ), call. = FALSE)
  }
  invisible(name)
}

#' Describe a data product as a contract
#'
#' @description
#' A contract is a plain description of a data product that holds no
#' data. It states what the columns are, what one row represents (its
#' grain), the finest geography the product may be shown at, and whether
#' disclosure control has been applied. See \code{\link{data_contracts}}
#' for how the constructors fit together.
#'
#' @param name Character. The name of the data product.
#' @param columns A named list of \code{\link{phs_data_column}()}
#'   objects, one per column in the product. The list names are the
#'   column names, and each name must be used only once. A column name
#'   must not begin with an underscore, and may only hold letters,
#'   digits, underscores and percent-encoded characters, with no spaces,
#'   the syntax the tabular metadata standard requires of a column's
#'   \code{name} property.
#' @param grain Character vector. The column or columns that together
#'   identify a single row of the data, for example \code{c("year",
#'   "hb_name")} when the product holds one row per year per health
#'   board. The general term for this is a primary key. Every entry must
#'   name a column present in \code{columns}, and no column may be named
#'   more than once. Use the single value \code{"not_applicable"} when
#'   the product has no row-identifying key at all, for example a raw
#'   event log where two identical rows can both be genuine.
#'   \code{"not_applicable"} must appear on its own, not alongside column
#'   names, and cannot be used when \code{columns} has a column literally
#'   named \code{"not_applicable"}.
#' @param lowest_geography Character. The finest geography the product
#'   may be shown at, for example \code{"S08"} for a health board or a
#'   data zone code for the smallest geography Scotland publishes. This
#'   is a rule about how the product may be presented, not a statement of
#'   which areas the underlying data covers, which is why it is not
#'   called a coverage or a resolution. Use \code{"not_applicable"} when
#'   the product has no geography. Required, with no default, so a
#'   product with no stated geography is visibly missing one rather than
#'   silently assumed to have none.
#' @param disclosure_control A \code{\link{phs_disclosure_control}()}
#'   object. Required for the same reason as \code{lowest_geography}.
#' @param metadata A \code{\link{phs_data_metadata}()} object, or
#'   \code{NULL}. Default \code{NULL}.
#' @param accreditation A \code{\link{phs_accreditation}()} object, or
#'   \code{NULL}. Default \code{NULL}.
#' @param conforms_to Character vector, or \code{NULL}. The address of a
#'   standard this product's data was produced to meet, for example the
#'   Code of Practice for Statistics. Default \code{NULL}.
#' @param legal_basis Character vector, or \code{NULL}. The address of
#'   the legislation that allows this data to be collected and published.
#'   A vector, because the power to collect data and the power to publish
#'   it are often granted separately. Default \code{NULL}.
#' @param version Integer. The contract version, increased whenever the
#'   shape of the product changes. Default \code{1L}.
#'
#' @return An object of class \code{phs_data_contract}.
#'
#' @family contracts
#' @export
phs_data_contract <- function(name, columns, grain, lowest_geography,
                              disclosure_control, metadata = NULL,
                              accreditation = NULL, conforms_to = NULL,
                              legal_basis = NULL, version = 1L) {
  validate_string(name, "name")

  if (!is.list(columns)) {
    stop(sprintf(
      "'columns' must be a non-empty named list of phs_data_column() objects, not %s",
      class(columns)[1]
    ), call. = FALSE)
  }
  if (length(columns) == 0L) {
    stop("'columns' must be a non-empty named list of phs_data_column() objects",
      call. = FALSE
    )
  }
  column_names <- names(columns)
  if (is.null(column_names) || any(!nzchar(column_names))) {
    stop("'columns' must be a named list, with every column given a name",
      call. = FALSE
    )
  }
  for (col_name in column_names) {
    validate_contract_column_name(col_name)
  }
  dup_columns <- unique(column_names[duplicated(column_names)])
  if (length(dup_columns) > 0L) {
    stop(sprintf(
      "'columns' names the column '%s' more than once. Each column name must be unique.",
      dup_columns[1L]
    ), call. = FALSE)
  }
  not_columns <- !vapply(columns, inherits, logical(1L), "phs_data_column")
  if (any(not_columns)) {
    stop(sprintf(
      "'columns' must contain only phs_data_column() objects. '%s' is not one.",
      column_names[which(not_columns)[1L]]
    ), call. = FALSE)
  }

  if (!is.character(grain)) {
    stop(sprintf(
      "'grain' must be a non-empty character vector naming one or more columns, not %s",
      class(grain)[1]
    ), call. = FALSE)
  }
  if (length(grain) == 0L) {
    stop("'grain' must be a non-empty character vector naming one or more columns",
      call. = FALSE
    )
  }
  if (identical(grain, "not_applicable")) {
    if ("not_applicable" %in% column_names) {
      stop(
        "'columns' has a column literally named 'not_applicable', which ",
        "collides with the value 'grain' uses to mean the product has no ",
        "row-identifying key. Rename the column to remove the clash.",
        call. = FALSE
      )
    }
  } else {
    if ("not_applicable" %in% grain) {
      stop(
        "'grain' can only use 'not_applicable' on its own, to mean the ",
        "product has no row-identifying key, not alongside column names.",
        call. = FALSE
      )
    }
    dup_grain <- unique(grain[duplicated(grain)])
    if (length(dup_grain) > 0L) {
      stop(sprintf(
        "'grain' names the column '%s' more than once. Each column may only identify a row once.",
        dup_grain[1L]
      ), call. = FALSE)
    }
    missing_grain <- setdiff(grain, column_names)
    if (length(missing_grain) > 0L) {
      stop(sprintf(
        "'grain' names columns that are not present in 'columns': %s",
        paste(sprintf("'%s'", missing_grain), collapse = ", ")
      ), call. = FALSE)
    }
  }

  validate_string(lowest_geography, "lowest_geography")

  if (!inherits(disclosure_control, "phs_disclosure_control")) {
    stop(sprintf(
      "'disclosure_control' must be a phs_disclosure_control() object, not %s",
      class(disclosure_control)[1]
    ), call. = FALSE)
  }

  if (!is.null(metadata) && !inherits(metadata, "phs_data_metadata")) {
    stop(sprintf(
      "'metadata' must be a phs_data_metadata() object, or NULL, not %s",
      class(metadata)[1]
    ), call. = FALSE)
  }

  if (!is.null(accreditation) && !inherits(accreditation, "phs_accreditation")) {
    stop(sprintf(
      "'accreditation' must be a phs_accreditation() object, or NULL, not %s",
      class(accreditation)[1]
    ), call. = FALSE)
  }

  if (!is.null(conforms_to)) {
    if (!is.character(conforms_to)) {
      stop(sprintf(
        "'conforms_to' must be a non-empty character vector, or NULL, not %s",
        class(conforms_to)[1]
      ), call. = FALSE)
    }
    if (length(conforms_to) == 0L || anyNA(conforms_to) || any(!nzchar(conforms_to))) {
      stop("'conforms_to' must be a non-empty character vector with no NA or empty-string entries",
        call. = FALSE
      )
    }
  }

  if (!is.null(legal_basis)) {
    if (!is.character(legal_basis)) {
      stop(sprintf(
        "'legal_basis' must be a non-empty character vector, or NULL, not %s",
        class(legal_basis)[1]
      ), call. = FALSE)
    }
    if (length(legal_basis) == 0L || anyNA(legal_basis) || any(!nzchar(legal_basis))) {
      stop("'legal_basis' must be a non-empty character vector with no NA or empty-string entries",
        call. = FALSE
      )
    }
  }

  validate_numeric(version, "version", min = 1)
  version <- as.integer(version)

  structure(
    list(
      name               = name,
      columns            = columns,
      grain              = grain,
      lowest_geography   = lowest_geography,
      disclosure_control = disclosure_control,
      metadata           = metadata,
      accreditation      = accreditation,
      conforms_to        = conforms_to,
      legal_basis        = legal_basis,
      version            = version
    ),
    class = "phs_data_contract"
  )
}
