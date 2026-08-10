#' Generate the machine-readable forms of a contract
#'
#' @description
#' A contract (see \code{\link{data_contracts}}) is written once, by a
#' person, in a shape meant for a person to read. This file turns that
#' same contract into forms meant for a machine to read instead, so
#' nobody has to hand-write either of them.
#'
#' \code{write_contract_metadata()} writes a tabular metadata sidecar
#' (a companion file kept next to the data, describing its shape)
#' using the W3C's Metadata Vocabulary for Tabular Data
#' (\url{https://www.w3.org/TR/tabular-metadata/}), the same standard
#' \code{\link{phs_data_column}()} already borrows its type names
#' from. A tool built against that standard, with no knowledge of
#' phsshiny, can check a data file against the sidecar directly. UK
#' government guidance on publishing tabular data
#' (\url{https://www.gov.uk/guidance/using-csv-file-format}) points
#' publishers at this same standard, which is also where the sidecar's
#' file name comes from. The standard's own default location for a
#' file called \code{admissions.csv} is
#' \code{admissions.csv-metadata.json}, beside it in the same folder.
#'
#' @param contract A \code{\link{phs_data_contract}()} object.
#' @param data_path Character. The path of the data file the sidecar
#'   describes, for example \code{"admissions.csv"}, not the path of
#'   the sidecar itself. The sidecar is written beside it, at this
#'   path with \code{"-metadata.json"} appended, following the
#'   standard's own naming convention rather than a name supplied by
#'   the caller.
#'
#' @return The sidecar's path, invisibly.
#'
#' @family contracts
#' @export
write_contract_metadata <- function(contract, data_path) {
  if (!inherits(contract, "phs_data_contract")) {
    stop(sprintf(
      "'contract' must be a phs_data_contract() object, not %s",
      class(contract)[1]
    ), call. = FALSE)
  }
  validate_string(data_path, "data_path")

  sidecar_path <- paste0(data_path, "-metadata.json")
  record <- sort_json_keys(build_table_schema_record(contract, data_path))

  # digits is fixed rather than left at jsonlite's own default, and no
  # timestamp is written anywhere, so writing the same contract twice
  # always produces the same bytes.
  json <- jsonlite::toJSON(record, auto_unbox = TRUE, pretty = TRUE, digits = 4)

  # "wb" opens the file in binary mode, writing exactly the bytes
  # given. A text-mode connection instead converts every newline to
  # match the operating system it runs on (for example turning "\n"
  # into "\r\n" on Windows), which would make the file differ between
  # machines even though its content has not changed.
  con <- file(sidecar_path, open = "wb")
  on.exit(close(con))
  writeLines(as.character(json), con, sep = "\n", useBytes = TRUE)

  invisible(sidecar_path)
}


# ==============================================================================
# Properties the standard does not define
# ==============================================================================
# Three properties a contract carries have no home in a published
# standard: the finest geography a product may be shown at, the
# disclosure control statement, and the accreditation record. The
# tabular metadata standard this file targets does not let a document
# invent a new short prefix for a term it does not already define (see
# "Names of Common Properties" in the standard), so each of the three
# is written out as a full address under a web address of this
# package's own choosing, rather than as a short name. Held as a
# single constant so the address only has to change in one place.
.phs_data_contract_ns <- "https://publichealthscotland.scot/ns/data-contract#"

.phs_term_lowest_geography   <- paste0(.phs_data_contract_ns, "lowest_geography")
.phs_term_disclosure_control <- paste0(.phs_data_contract_ns, "disclosure_control")
.phs_term_accreditation      <- paste0(.phs_data_contract_ns, "accreditation")


# ==============================================================================
# Column type mapping
# ==============================================================================
# phs_data_column()'s type names were chosen to already be the tabular
# metadata standard's own built-in datatype names (checked against the
# standard's own list, rather than assumed), so every one of them
# carries straight across unchanged. The table is still kept explicit
# here, so a future mismatch would show up as a missing entry rather
# than being silently assumed for every column a contract holds.
.phs_csvw_datatype <- c(
  integer  = "integer",
  number   = "number",
  string   = "string",
  date     = "date",
  datetime = "datetime",
  boolean  = "boolean",
  gYear    = "gYear"
)

# Columns are matched to a data file's columns by position under this
# standard, not by name, so this is called once per column, walking
# contract$columns in the order the contract already holds them, and
# the resulting entries are never reordered afterwards.
column_to_table_schema_entry <- function(name, column) {
  list(
    name     = name,
    datatype = unname(.phs_csvw_datatype[[column$type]]),
    required = isTRUE(column$required),
    null     = column$null
  )
}

# The standard's primary key property takes a single column reference
# or an array of them. A grain of "not_applicable" means the product
# has no row-identifying key at all, which is expressed by leaving the
# property out entirely, rather than writing an empty or placeholder
# value for it.
grain_to_primary_key <- function(grain) {
  if (identical(grain, "not_applicable")) NULL else grain
}

disclosure_control_term_value <- function(disclosure_control) {
  out <- list(status = disclosure_control$status)
  if (!is.null(disclosure_control$method)) out$method <- disclosure_control$method
  if (!is.null(disclosure_control$date)) out$date <- format(disclosure_control$date)
  out
}

accreditation_term_value <- function(accreditation) {
  out <- list(designation = accreditation$designation)
  if (!is.null(accreditation$issuer)) out$issuer <- accreditation$issuer
  if (!is.null(accreditation$date)) out$date <- format(accreditation$date)
  out
}

# Builds the sidecar as a plain R list shaped for jsonlite::toJSON(),
# with keys in whatever order they were assembled here. Key order is
# fixed up afterwards by sort_json_keys(), kept as a separate step so
# this function reads as "what the sidecar contains" without also
# carrying the determinism concern.
build_table_schema_record <- function(contract, data_path) {
  metadata <- contract$metadata

  record <- list(
    "@context" = "http://www.w3.org/ns/csvw",
    url        = basename(data_path)
  )

  # dc: is one of the prefixes the standard's own default context
  # already declares, so using it here is not declaring a new short
  # name, only using one the standard already recognises.
  if (!is.null(metadata) && !is.null(metadata$title)) {
    record[["dc:title"]] <- metadata$title
  }
  if (!is.null(metadata) && !is.null(metadata$description)) {
    record[["dc:description"]] <- metadata$description
  }

  record[[.phs_term_lowest_geography]] <- contract$lowest_geography
  record[[.phs_term_disclosure_control]] <- disclosure_control_term_value(
    contract$disclosure_control
  )
  if (!is.null(contract$accreditation)) {
    record[[.phs_term_accreditation]] <- accreditation_term_value(contract$accreditation)
  }

  column_names <- names(contract$columns)
  columns <- lapply(seq_along(contract$columns), function(i) {
    column_to_table_schema_entry(column_names[[i]], contract$columns[[i]])
  })

  schema <- list(columns = columns)
  primary_key <- grain_to_primary_key(contract$grain)
  if (!is.null(primary_key)) schema$primaryKey <- primary_key

  record$tableSchema <- schema

  record
}

# Sorts the names of every JSON object in x, working through the whole
# structure, so writing out the same contract as JSON text always
# produces the same key order, regardless of the order the fields
# happened to be assembled in above. A JSON array (an R list with no
# names, such as the column list) is left in the order it already has,
# since that order is the whole point of the "columns" property, and
# sorting it would describe the data file wrongly. method = "radix"
# sorts by raw byte value rather than by the machine's own locale, so
# the same names sort the same way wherever this runs.
sort_json_keys <- function(x) {
  if (is.list(x)) {
    nms <- names(x)
    if (!is.null(nms) && all(nzchar(nms))) {
      x <- x[order(nms, method = "radix")]
    }
    x <- lapply(x, sort_json_keys)
  }
  x
}


# ==============================================================================
# The dataset record
# ==============================================================================
# A shorter record than the tabular metadata sidecar above, meant for
# a data catalogue or search service to index the product by, rather
# than for a tool to check a data file's shape against. It uses the
# Dublin Core Metadata Terms and DCAT (the Data Catalog Vocabulary)
# that phs_data_metadata() already documents its own fields against,
# so a reader already familiar with either standard recognises the
# property names. Kept internal because, unlike the sidecar, nothing
# reads this by a fixed file name or location, so there is nothing yet
# for a public contract to promise about its shape.
contract_as_dataset_record <- function(contract) {
  metadata <- contract$metadata

  # A title is preferred from the metadata, since that is the
  # considered, publication-facing name a product's own author chose.
  # The contract's own name is used instead when no metadata was
  # supplied, so a record can still be built from the minimum a
  # contract requires.
  title <- if (!is.null(metadata) && !is.null(metadata$title)) {
    metadata$title
  } else {
    contract$name
  }

  record <- list(
    "@context" = list(
      dc   = "http://purl.org/dc/terms/",
      dcat = "http://www.w3.org/ns/dcat#"
    ),
    "@type"    = "dcat:Dataset",
    "dc:title" = title
  )

  if (!is.null(metadata)) {
    if (!is.null(metadata$description)) {
      record[["dc:description"]] <- metadata$description
    }
    if (!is.null(metadata$identifier)) {
      record[["dc:identifier"]] <- metadata$identifier
    }
    if (!is.null(metadata$licence)) {
      record[["dc:license"]] <- metadata$licence
    }
    # coverage is documented as "the spatial or time period the
    # product covers", which is both space and time together. Dublin
    # Core's own "coverage" term is defined as "the spatial or
    # temporal topic of the resource", a near-verbatim match, whereas
    # its "temporal" term is scoped to time alone and expects a
    # structured range rather than the free-text sentence this field
    # holds.
    if (!is.null(metadata$coverage)) {
      record[["dc:coverage"]] <- metadata$coverage
    }
    if (!is.null(metadata$sources)) {
      record[["dc:source"]] <- lapply(metadata$sources, source_derivation_entry)
    }
  }

  record
}

# One entry in the dataset record's source list, expressing what this
# source contributed to the product (its own subject records, another
# source's records linked in, or a lookup used only to label a code)
# alongside the register the source's own code belongs to. Dublin
# Core's "Source" term is defined as a related resource the described
# resource is derived from, which is exactly this relationship.
source_derivation_entry <- function(source) {
  out <- list(
    value        = source$value,
    scheme       = source$scheme,
    contribution = source$contribution
  )
  if (!is.null(source$label)) out$label <- source$label
  if (!is.null(source$landing_page)) out$landing_page <- source$landing_page
  out
}
