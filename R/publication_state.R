#' Publication state files
#'
#' @description
#' phsshiny publications surface a group of governance / metadata
#' YAML files that live in the consumer-app project under the
#' conventional location \code{meta/}, sibling of \code{app.R}. Files
#' are read once at app build time, validated against a registered
#' schema, and surfaced through the framework (about pages, header
#' meta-strip, captions, ...) so users don't need to write any glue
#' code.
#'
#' Two files included:
#'
#' \describe{
#'   \item{\code{meta/phs-app-history.yml}}{App-version releases. Surfaced on
#'     about-app as a "Release history" table.}
#'   \item{\code{meta/phs-data-history.yml}}{Data refreshes. Surfaced on
#'     about-data as an "Update history" table and drives the home-page
#'     header meta-strip (publication date, period covered, next update).}
#' }
#'
#' @section Where these files live:
#' Convention over configuration. State files must live under
#' \code{meta/} at the root of the consumer app (alongside \code{app.R}).
#' Deployment pipelines, CI scripts, and human reviewers all know
#' exactly where to look without per-file plumbing. Future files
#' (e.g. \code{phs-data-quality.yml}, \code{phs-data-methodology.yml})
#' will join them in the same directory.
#'
#' For tests and unusual environments two escape hatches exist:
#' \itemize{
#'   \item Pass an explicit \code{path = ...} to any helper.
#'   \item Set \code{getOption("phsshiny.<schema>_file")} to redirect a
#'     single file without changing the working directory.
#' }
#'
#' @section Architecture:
#' Every state file is described by a \emph{schema} - a small object
#' that knows the file's filename, the YAML key under which entries
#' live ("collection key"), the field that uniquely identifies an
#' entry ("entry key"), and the required / optional fields per entry.
#' Schemas register at package load via \code{.onLoad} into an internal
#' registry, and consumers never see the schema layer directly. Adding a
#' new file type later (e.g. \code{phs-data-quality.yml}) is a single
#' \code{register_state_schema()} call plus a thin CRUD wrapper -
#' validation, path discovery, atomic writes, sort order, and template
#' generation are all inherited from the generic helpers below.
#'
#' @section CRUD shape:
#' Public helpers follow the CRUD verb convention so the API maps
#' cleanly onto deployment-pipeline scripts. The namespace includes:
#'
#' \itemize{
#'   \item \code{phs_create_<thing>_release(...)}
#'   \item \code{phs_read_<thing>_history(path = NULL)} - list (newest first)
#'   \item \code{phs_read_<thing>_release(key, path = NULL)} - single entry by key
#' }
#'
#' @name publication-state
#' @keywords internal
NULL


# =============================================================================
# Schema registry
# =============================================================================
# A schema is an inert list describing the YAML file's shape. Schemas live
# in `.phs_state_schemas` (a private environment) and register at package
# load via .onLoad. Tests can register additional schemas
# directly to exercise the generic helpers without polluting the
# defaults; use `unregister_state_schema()` in test teardown.

.phs_state_schemas <- new.env(parent = emptyenv())


#' Construct a state-file schema
#'
#' @param name Character. Internal schema name (e.g. \code{"app_history"}).
#' @param filename Character. The YAML filename consumers create at the
#'   project root (e.g. \code{"phs-app-history.yml"}).
#' @param collection_key Character. The top-level YAML key under which
#'   entries live (e.g. \code{"releases"}).
#' @param entry_key Character. The entry-level field that uniquely
#'   identifies an entry within the collection (e.g. \code{"version"}).
#'   Used for de-duplication and ordering.
#' @param required_fields Character vector. Fields each entry must
#'   supply. \code{entry_key} is auto-included.
#' @param optional_fields Character vector. Fields entries MAY supply.
#' @param order_by Character or \code{NULL}. Field to sort entries by.
#'   Defaults to \code{entry_key}. Set to a different field when the
#'   identity field doesn't sort meaningfully (e.g. version strings
#'   -> sort by \code{date} instead).
#' @param order_dir One of \code{"desc"} (default, newest first) or
#'   \code{"asc"}.
#' @param schema_version Integer. The on-disk \code{schema_version} value
#'   this schema understands. Files with a different version trigger a
#'   hard error directing consumers at the documented migration path.
#'
#' @return An object of class \code{phs_state_schema}.
#' @keywords internal
new_state_schema <- function(name,
                             filename,
                             collection_key,
                             entry_key,
                             required_fields,
                             optional_fields = character(),
                             order_by = NULL,
                             order_dir = c("desc", "asc"),
                             schema_version = 1L) {
  order_dir <- match.arg(order_dir)
  required <- unique(c(entry_key, required_fields))

  structure(
    list(
      name            = name,
      filename        = filename,
      collection_key  = collection_key,
      entry_key       = entry_key,
      required_fields = required,
      optional_fields = setdiff(optional_fields, required),
      order_by        = order_by %||% entry_key,
      order_dir       = order_dir,
      schema_version  = as.integer(schema_version)
    ),
    class = "phs_state_schema"
  )
}


#' Register / look up / clear a state-file schema
#'
#' @description
#' \code{register_state_schema()} is idempotent - re-registering an
#' existing name overwrites it. Tests use \code{unregister_state_schema()}
#' to clean up after themselves, and production code never calls it.
#'
#' @param schema A \code{phs_state_schema} (for register).
#' @param name Character (for get / unregister).
#' @keywords internal
register_state_schema <- function(schema) {
  stopifnot(inherits(schema, "phs_state_schema"))
  assign(schema$name, schema, envir = .phs_state_schemas)
  invisible(schema)
}

#' @rdname register_state_schema
#' @keywords internal
get_state_schema <- function(name) {
  if (!exists(name, envir = .phs_state_schemas, inherits = FALSE)) {
    stop(sprintf("Unknown state schema: '%s'", name), call. = FALSE)
  }
  get(name, envir = .phs_state_schemas, inherits = FALSE)
}

#' @rdname register_state_schema
#' @keywords internal
unregister_state_schema <- function(name) {
  if (exists(name, envir = .phs_state_schemas, inherits = FALSE)) {
    rm(list = name, envir = .phs_state_schemas)
  }
  invisible(NULL)
}


# =============================================================================
# File-path discovery
# =============================================================================
#
# Convention: state files live in `<app-root>/meta/`. The directory is a
# sibling of `app.R` and is committed to git as the canonical record of
# the app's governance state. There is no walk-up search, no project-
# marker discovery and no per-file path argument on the public API: the
# location is fixed so deployment pipelines, CI scripts and people all
# know where to look without having to ask.
#
# Two escape hatches survive for testing and unusual environments:
#
#   1. Explicit `path` argument on the internal helpers
#      (find_state_file, read_state_file, write_state_entry). The
#      public CRUD functions also accept `path` so tests don't need
#      to set the option globally.
#   2. getOption("phsshiny.<schema_name>_file") - typically used by
#      tests to redirect a single file without touching the working
#      directory.
#
# `state_file_path()` returns the conventional path without checking
# whether it exists, that's a separate concern owned by the caller
# (read returns empty list on absence; write creates the directory).

#' Conventional path for a state file
#'
#' @description
#' Returns \code{<getwd()>/meta/<schema$filename>}. The path is returned
#' regardless of whether the file or directory exists. Callers are
#' responsible for creating it on write or returning empty on read.
#'
#' @param schema A \code{phs_state_schema}.
#' @return Character. The conventional path.
#' @keywords internal
state_file_path <- function(schema) {
  file.path(getwd(), "meta", schema$filename)
}


#' Locate a state file on disk
#'
#' @description
#' Resolves a state file's path with the precedence:
#' \enumerate{
#'   \item Explicit \code{path} argument (when supplied, returned as-is).
#'   \item \code{getOption("phsshiny.<schema_name>_file")} override.
#'   \item Conventional \code{state_file_path(schema)}.
#' }
#'
#' Returns the absolute path string when the file exists, or \code{NULL}
#' otherwise. Callers decide what to do with NULL (read returns an
#' empty list, write paths come from \code{state_file_path()} directly
#' so they can create the file).
#'
#' @param schema A \code{phs_state_schema}.
#' @param path Optional explicit path.
#' @return Character path or \code{NULL}.
#' @keywords internal
find_state_file <- function(schema, path = NULL) {
  candidate <- if (!is.null(path)) {
    path
  } else {
    opt_key <- paste0("phsshiny.", schema$name, "_file")
    getOption(opt_key) %||% state_file_path(schema)
  }
  if (file.exists(candidate)) normalizePath(candidate, mustWork = FALSE) else NULL
}


# =============================================================================
# Pure parse / validate / sort
# =============================================================================
# These three are deliberately I/O-free so unit tests can drive them
# with in-memory inputs. The composed `read_state_file()` wrapper
# below is the only function in this file that touches the filesystem
# beyond find_state_file.

#' Parse YAML text into a state-collection list
#'
#' @description
#' Wraps \code{yaml::yaml.load} so callers receive a normalised list
#' rather than YAML's mixed list/vector output. NULL on empty input.
#'
#' @param text Character (potentially multi-line) YAML body.
#' @keywords internal
parse_state_yaml <- function(text) {
  if (is.null(text) || !nzchar(paste(text, collapse = ""))) {
    return(NULL)
  }
  yaml::yaml.load(paste(text, collapse = "\n"))
}


#' Validate a parsed state-collection against its schema
#'
#' @description
#' Hard-fails on:
#' \itemize{
#'   \item Missing or unsupported \code{schema_version}.
#'   \item Missing collection key.
#'   \item Any entry missing a required field.
#' }
#'
#' Returns the validated, normalised list of entries (collection
#' contents only - top-level wrapping is stripped). Each entry is a
#' plain named list with required fields populated and optional fields
#' carried through.
#'
#' @param schema A \code{phs_state_schema}.
#' @param parsed Output of \code{parse_state_yaml}.
#' @return List of entry lists.
#' @keywords internal
validate_state_collection <- function(schema, parsed) {
  if (is.null(parsed)) {
    return(list())
  }

  if (!is.list(parsed)) {
    stop(
      sprintf(
        "State file for schema '%s' must be a YAML mapping",
        schema$name
      ),
      call. = FALSE
    )
  }

  ver <- parsed$schema_version
  if (is.null(ver)) {
    stop(
      sprintf(
        "State file for schema '%s' is missing top-level `schema_version`. ",
        schema$name
      ),
      "Expected schema_version: ", schema$schema_version,
      call. = FALSE
    )
  }
  if (!identical(as.integer(ver), schema$schema_version)) {
    stop(
      sprintf(
        paste0(
          "State file for schema '%s' declares schema_version: %s but this ",
          "version of phsshiny supports schema_version: %s. "
        ),
        schema$name, ver, schema$schema_version
      ),
      "Upgrade phsshiny or migrate the file to match.",
      call. = FALSE
    )
  }

  entries <- parsed[[schema$collection_key]]
  if (is.null(entries)) {
    return(list())
  }

  if (!is.list(entries) || (length(entries) > 0L && !is.list(entries[[1L]]))) {
    stop(
      sprintf(
        "State file for schema '%s' must hold `%s:` as a list of entries",
        schema$name, schema$collection_key
      ),
      call. = FALSE
    )
  }

  for (i in seq_along(entries)) {
    entry <- entries[[i]]
    missing <- setdiff(schema$required_fields, names(entry))
    if (length(missing) > 0L) {
      stop(
        sprintf(
          "State file for schema '%s': entry %d is missing required field(s): %s",
          schema$name, i, paste(missing, collapse = ", ")
        ),
        call. = FALSE
      )
    }
  }

  entries
}


#' Sort a validated state collection per schema
#'
#' @param schema A \code{phs_state_schema}.
#' @param entries Output of \code{validate_state_collection}.
#' @return Re-ordered list.
#' @keywords internal
sort_state_collection <- function(schema, entries) {
  if (length(entries) <= 1L) {
    return(entries)
  }

  order_field <- schema$order_by
  keys <- vapply(entries, function(e) {
    val <- e[[order_field]]
    # Coerce dates to character so a mixed list (Date + character) sorts
    # consistently. ISO-8601 strings sort identically to Date objects.
    if (inherits(val, "Date")) {
      return(format(val))
    }
    if (is.null(val)) {
      return(NA_character_)
    }
    as.character(val)
  }, character(1))

  decreasing <- identical(schema$order_dir, "desc")
  entries[order(keys, decreasing = decreasing, na.last = TRUE)]
}


# =============================================================================
# Read / write (file I/O wrappers)
# =============================================================================

#' Read a state file end-to-end
#'
#' @description
#' Composes \code{find_state_file} + \code{parse_state_yaml} +
#' \code{validate_state_collection} + \code{sort_state_collection}.
#' Returns an empty list when the file is absent (consumers decide
#' whether absence is an error). Hard-errors on malformed content.
#'
#' @param schema A \code{phs_state_schema}.
#' @param path Optional explicit path.
#' @return List of entries (newest first by default).
#' @keywords internal
read_state_file <- function(schema, path = NULL) {
  resolved <- find_state_file(schema, path = path)
  if (is.null(resolved)) {
    return(list())
  }

  text <- readLines(resolved, warn = FALSE)
  parsed <- parse_state_yaml(text)
  entries <- validate_state_collection(schema, parsed)
  sort_state_collection(schema, entries)
}


#' Write a new entry to a state file
#'
#' @description
#' Reads the existing file (if any), validates the new entry, refuses
#' duplicate entry-keys, appends, and writes atomically (tempfile +
#' rename). Returns the post-write entry list invisibly so callers can
#' confirm what has persisted.
#'
#' @param schema A \code{phs_state_schema}.
#' @param entry Named list. Must contain all \code{schema$required_fields}.
#' @param path Optional explicit path. When NULL and no file exists,
#'   creates one at \code{file.path(getwd(), schema$filename)}.
#' @return Invisible list of entries (sorted, newest first).
#' @keywords internal
write_state_entry <- function(schema, entry, path = NULL) {
  stopifnot(is.list(entry))

  missing <- setdiff(schema$required_fields, names(entry))
  if (length(missing) > 0L) {
    stop(
      sprintf(
        "Entry for schema '%s' is missing required field(s): %s",
        schema$name, paste(missing, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  # Resolve the target path. find_state_file() is read-only (returns
  # NULL when the file doesn't exist), but for writes we need a
  # writable path whether or not the file is there yet. Resolution:
  #
  #   1. explicit `path` (whether or not it exists)
  #   2. getOption("phsshiny.<name>_file") override (whether or not it exists)
  #   3. state_file_path(schema)  -> <getwd()>/meta/<filename>
  #
  # Auto-create the parent directory so the very first
  # phs_create_*() call doesn't have to be preceded by a manual
  # mkdir. dir.create with recursive=TRUE is a no-op when the
  # directory already exists.
  out_path <- if (!is.null(path)) {
    path
  } else {
    opt_key <- paste0("phsshiny.", schema$name, "_file")
    getOption(opt_key) %||% state_file_path(schema)
  }
  dir.create(dirname(out_path), recursive = TRUE, showWarnings = FALSE)

  existing <- if (file.exists(out_path)) {
    read_state_file(schema, path = out_path)
  } else {
    list()
  }

  # De-duplication: refuse to silently overwrite an existing entry with
  # the same entry-key. Update operations belong on `phs_update_*` (not
  # shipped in this PR) - silently overwriting from a `create_*` would
  # surprise users and lose data.
  new_key <- as.character(entry[[schema$entry_key]])
  existing_keys <- vapply(
    existing, function(e) as.character(e[[schema$entry_key]]),
    character(1)
  )
  if (new_key %in% existing_keys) {
    stop(
      sprintf(
        paste0(
          "An entry with %s = '%s' already exists in '%s'. Use ",
          "phs_update_*() (not yet implemented) to modify, or remove ",
          "the existing entry by hand."
        ),
        schema$entry_key, new_key, schema$filename
      ),
      call. = FALSE
    )
  }

  combined <- c(existing, list(entry))

  payload <- stats::setNames(
    list(schema$schema_version, combined),
    c("schema_version", schema$collection_key)
  )

  # Atomic write: serialise to a tempfile in the same directory as the
  # target, then rename. If the rename fails the partial file is the
  # tempfile - the next read still returns the prior contents.
  tmp <- tempfile(tmpdir = dirname(out_path), fileext = ".yml.tmp")
  on.exit(unlink(tmp), add = TRUE)
  yaml::write_yaml(payload, tmp, indent = 2)
  if (!file.rename(tmp, out_path)) {
    stop(
      sprintf("Atomic rename failed when writing '%s'", out_path),
      call. = FALSE
    )
  }
  on.exit(NULL) # rename succeeded; nothing to clean up.

  invisible(sort_state_collection(schema, combined))
}


# =============================================================================
# Schema registrations (built-ins)
# =============================================================================
# Called from .onLoad. Public-API CRUD wrappers below look the schema up by
# name, never construct one inline, so future contributors adding a new file
# type only need to register a schema and write a thin CRUD wrapper.

register_builtin_state_schemas <- function() {
  register_state_schema(new_state_schema(
    name            = "app_history",
    filename        = "phs-app-history.yml",
    collection_key  = "releases",
    entry_key       = "version",
    required_fields = c("date"),
    optional_fields = c("notes"),
    # Versions sort lexicographically only when zero-padded, which we
    # cannot enforce. Sort by date so 1.10.0 ranks above 1.9.0 by
    # release order rather than string order.
    order_by        = "date",
    order_dir       = "desc",
    schema_version  = 1L
  ))

  register_state_schema(new_state_schema(
    name            = "data_history",
    filename        = "phs-data-history.yml",
    collection_key  = "updates",
    entry_key       = "date",
    required_fields = character(),
    optional_fields = c("period_covered", "next_update", "sources", "notes"),
    order_by        = "date",
    order_dir       = "desc",
    schema_version  = 1L
  ))
}


# =============================================================================
# Public API: app history
# =============================================================================

#' Record a new app release (in development)
#'
#' @description
#' Appends an entry to \code{phs-app-history.yml}. Each entry records a
#' code / version release: the version string, the release date, and an
#' optional \code{notes} field. The file is rendered in reverse-
#' chronological order on the about-app page's "Release history"
#' section.
#'
#' @param version Character. Semantic version string (e.g. \code{"1.2.0"}).
#'   Must be unique within the file - re-recording the same version
#'   raises an error so deployment scripts don't silently lose audit data.
#' @param date Date or character coerced via \code{as.Date}. Defaults to
#'   today.
#' @param notes Character or \code{NULL}. One-line release note.
#' @param path Character or \code{NULL}. Optional explicit path to the
#'   YAML file - typically only used in tests. When \code{NULL} (the
#'   normal case) the conventional location
#'   \code{meta/phs-app-history.yml} relative to the working directory
#'   is used. \code{getOption("phsshiny.app_history_file")} also takes
#'   precedence over the convention when set.
#'
#' @return Invisible list of all release entries (newest first).
#'
#' @examples
#' \dontrun{
#' phs_create_app_release(
#'   version = "1.2.0",
#'   date    = "2026-03-14",
#'   notes   = "Adds breakdown by HSCP."
#' )
#' }
#'
#' @seealso \code{\link{phs_read_app_history}()},
#'   \code{\link{phs_create_data_release}()}.
#' @family state
#' @keywords internal
phs_create_app_release <- function(version, date = Sys.Date(),
                                   notes = NULL, path = NULL) {
  validate_string(version, "version")
  date <- tryCatch(as.Date(date), error = function(e) as.Date(NA))
  if (is.na(date)) stop("`date` could not be coerced to Date", call. = FALSE)
  if (!is.null(notes)) validate_string(notes, "notes")

  entry <- list(version = version, date = format(date))
  if (!is.null(notes)) entry$notes <- notes

  write_state_entry(get_state_schema("app_history"), entry, path = path)
}

#' Read the app release history (in development)
#'
#' @inheritParams phs_create_app_release
#' @return List of release entries (newest first). Empty list when no
#'   file is present.
#' @family state
#' @keywords internal
phs_read_app_history <- function(path = NULL) {
  read_state_file(get_state_schema("app_history"), path = path)
}

#' Read a specific app release (in development)
#'
#' @inheritParams phs_create_app_release
#' @return Named list (the entry) or \code{NULL} when not found.
#' @family state
#' @keywords internal
phs_read_app_release <- function(version, path = NULL) {
  validate_string(version, "version")
  history <- phs_read_app_history(path = path)
  match <- Filter(function(e) identical(as.character(e$version), version), history)
  if (length(match) == 0L) NULL else match[[1L]]
}


# =============================================================================
# Public API: data history
# =============================================================================

#' Record a data release (in development)
#'
#' @description
#' Appends an entry to \code{phs-data-history.yml}. Each entry records a
#' data refresh: the refresh date, the period the data covers, the next
#' planned update, source references and free-text notes. The file
#' drives the about-data "Update history" table and the publication
#' header's meta-strip (publication date / period covered / next
#' update). The meta-strip resolves to the latest entry whose date is on
#' or before today.
#'
#' @param date Date or character coerced via \code{as.Date}. Defaults to
#'   today. Must be unique within the file.
#' @param period_covered Character or \code{NULL}. Free-text label
#'   ("Q4 2025", "2024-25", ...).
#' @param next_update Date or character coerced via \code{as.Date}, or
#'   \code{NULL}. Planned date of the next data refresh.
#' @param sources Character vector or \code{NULL}. Source identifiers
#'   ("SMR01", "NRS Population Estimates", ...). Forms the join key with
#'   future per-source files (data quality, methodology) once those land.
#' @param notes Character or \code{NULL}. One-line note (e.g.
#'   \code{"Provisional figures."}).
#' @param path Character or \code{NULL}. Optional explicit path - typically
#'   only used in tests. When \code{NULL} (the normal case) the
#'   conventional location \code{meta/phs-data-history.yml} relative to
#'   the working directory is used.
#'   \code{getOption("phsshiny.data_history_file")} also takes precedence
#'   over the convention when set.
#'
#' @return Invisible list of all data-release entries (newest first).
#'
#' @examples
#' \dontrun{
#' phs_create_data_release(
#'   date           = "2026-03-14",
#'   period_covered = "Q4 2025",
#'   next_update    = "2026-06-13",
#'   sources        = c("SMR01", "NRS Population Estimates"),
#'   notes          = "Provisional figures."
#' )
#' }
#'
#' @seealso \code{\link{phs_read_data_history}()},
#'   \code{\link{phs_create_app_release}()}.
#' @family state
#' @keywords internal
phs_create_data_release <- function(date = Sys.Date(),
                                    period_covered = NULL,
                                    next_update = NULL,
                                    sources = NULL,
                                    notes = NULL,
                                    path = NULL) {
  date <- tryCatch(as.Date(date), error = function(e) as.Date(NA))
  if (is.na(date)) stop("`date` could not be coerced to Date", call. = FALSE)
  if (!is.null(period_covered)) validate_string(period_covered, "period_covered")
  if (!is.null(next_update)) {
    next_update <- as.Date(next_update)
    if (is.na(next_update)) {
      stop("`next_update` could not be coerced to Date", call. = FALSE)
    }
  }
  if (!is.null(sources) && !is.character(sources)) {
    stop("`sources` must be a character vector or NULL", call. = FALSE)
  }
  if (!is.null(notes)) validate_string(notes, "notes")

  entry <- list(date = format(date))
  if (!is.null(period_covered)) entry$period_covered <- period_covered
  if (!is.null(next_update)) entry$next_update <- format(next_update)
  if (!is.null(sources)) entry$sources <- as.list(sources)
  if (!is.null(notes)) entry$notes <- notes

  write_state_entry(get_state_schema("data_history"), entry, path = path)
}

#' Read the data release history (in development)
#'
#' @inheritParams phs_create_data_release
#' @return List of data-release entries (newest first). Empty list when
#'   no file is present.
#' @family state
#' @keywords internal
phs_read_data_history <- function(path = NULL) {
  read_state_file(get_state_schema("data_history"), path = path)
}

#' Read a specific data release (in development)
#'
#' @inheritParams phs_create_data_release
#' @return Named list (the entry) or \code{NULL} when not found.
#' @family state
#' @keywords internal
phs_read_data_release <- function(date, path = NULL) {
  date <- tryCatch(as.Date(date), error = function(e) as.Date(NA))
  if (is.na(date)) stop("`date` could not be coerced to Date", call. = FALSE)
  iso <- format(date)
  history <- phs_read_data_history(path = path)
  match <- Filter(function(e) identical(as.character(e$date), iso), history)
  if (length(match) == 0L) NULL else match[[1L]]
}


# =============================================================================
# Resolution helpers
# =============================================================================

#' Resolve the "current" data release
#'
#' @description
#' The header meta-strip and any consumer code asking "what data is
#' showing right now?" reads the latest entry whose \code{date} is on
#' or before \code{today}. Future-dated entries are ignored, they
#' may represent planned releases that haven't happened yet.
#'
#' @param history List of data-release entries (newest first), e.g.
#'   the output of \code{phs_read_data_history()}.
#' @param today Date. Defaults to \code{Sys.Date()}, passable for
#'   testing.
#'
#' @return The matching entry list, or \code{NULL} when no entry is
#'   on-or-before \code{today}.
#' @keywords internal
resolve_current_data_release <- function(history, today = Sys.Date()) {
  if (length(history) == 0L) {
    return(NULL)
  }
  today <- as.Date(today)

  past <- Filter(function(e) {
    d <- tryCatch(as.Date(e$date), error = function(err) NA)
    !is.na(d) && d <= today
  }, history)

  if (length(past) == 0L) {
    return(NULL)
  }

  # The history is already ordered newest-first; the first past-or-
  # present entry is the current one.
  past[[1L]]
}
