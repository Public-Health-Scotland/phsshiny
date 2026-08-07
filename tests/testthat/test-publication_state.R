# Tests for the publication-state framework.
#
# Two layers under test:
#   1. Pure functions (parse / validate / sort) - in-memory inputs only.
#   2. File I/O wrappers (read / write) and public CRUD - tempfile-backed.
#
# The pure functions are exercised most heavily; the wrappers only
# verify the I/O glue (tempfile -> rename -> read-back round-trip) and
# the de-duplication contract on create.

# Internal accessors -----------------------------------------------------------

new_state_schema             <- phsshiny:::new_state_schema
register_state_schema        <- phsshiny:::register_state_schema
get_state_schema             <- phsshiny:::get_state_schema
unregister_state_schema      <- phsshiny:::unregister_state_schema
parse_state_yaml             <- phsshiny:::parse_state_yaml
validate_state_collection    <- phsshiny:::validate_state_collection
sort_state_collection        <- phsshiny:::sort_state_collection
read_state_file              <- phsshiny:::read_state_file
write_state_entry            <- phsshiny:::write_state_entry
find_state_file              <- phsshiny:::find_state_file
resolve_current_data_release <- phsshiny:::resolve_current_data_release


# ==============================================================================
# Schema constructor + registry
# ==============================================================================

test_that("new_state_schema auto-includes entry_key in required_fields", {
  s <- new_state_schema(
    name            = "demo",
    filename        = "demo.yml",
    collection_key  = "items",
    entry_key       = "id",
    required_fields = c("date"),
    optional_fields = c("notes")
  )
  expect_setequal(s$required_fields, c("id", "date"))
  expect_equal(s$optional_fields, "notes")
  # Default order_by falls back to entry_key.
  expect_equal(s$order_by, "id")
  expect_equal(s$order_dir, "desc")
})

test_that("register / get / unregister round-trip", {
  s <- new_state_schema("demo_reg", "demo.yml", "items", "id",
                        required_fields = "date")
  on.exit(unregister_state_schema("demo_reg"), add = TRUE)
  register_state_schema(s)
  expect_identical(get_state_schema("demo_reg"), s)

  unregister_state_schema("demo_reg")
  expect_error(get_state_schema("demo_reg"), "Unknown state schema")
})


# ==============================================================================
# Parse / validate / sort (pure)
# ==============================================================================

test_that("parse_state_yaml returns NULL for empty input", {
  expect_null(parse_state_yaml(NULL))
  expect_null(parse_state_yaml(""))
  expect_null(parse_state_yaml(c("", "")))
})

test_that("parse_state_yaml round-trips a simple document", {
  text <- c(
    "schema_version: 1",
    "releases:",
    "  - version: '1.0.0'",
    "    date: 2026-05-10",
    "    notes: 'Initial release.'"
  )
  parsed <- parse_state_yaml(text)
  expect_equal(parsed$schema_version, 1L)
  expect_length(parsed$releases, 1L)
  expect_equal(parsed$releases[[1L]]$version, "1.0.0")
  expect_equal(parsed$releases[[1L]]$notes, "Initial release.")
})

test_that("validate_state_collection rejects missing schema_version", {
  s <- get_state_schema("app_history")
  expect_error(
    validate_state_collection(s, list(releases = list())),
    "missing top-level"
  )
})

test_that("validate_state_collection rejects unsupported schema_version", {
  s <- get_state_schema("app_history")
  expect_error(
    validate_state_collection(s, list(schema_version = 999, releases = list())),
    "schema_version: 999"
  )
})

test_that("validate_state_collection accepts an empty collection", {
  s <- get_state_schema("app_history")
  out <- validate_state_collection(s, list(schema_version = 1L, releases = NULL))
  expect_equal(out, list())
})

test_that("validate_state_collection rejects entries missing required fields", {
  s <- get_state_schema("app_history")
  parsed <- list(
    schema_version = 1L,
    releases = list(
      list(version = "1.0.0")  # missing `date`
    )
  )
  expect_error(
    validate_state_collection(s, parsed),
    "missing required field"
  )
})

test_that("validate_state_collection passes through optional fields untouched", {
  s <- get_state_schema("app_history")
  parsed <- list(
    schema_version = 1L,
    releases = list(
      list(version = "1.0.0", date = "2026-05-10", notes = "Initial.")
    )
  )
  out <- validate_state_collection(s, parsed)
  expect_equal(out[[1L]]$notes, "Initial.")
})

test_that("sort_state_collection orders desc by default (newest first)", {
  s <- get_state_schema("app_history")
  entries <- list(
    list(version = "0.9.0", date = "2025-12-01"),
    list(version = "1.0.0", date = "2026-05-10"),
    list(version = "0.5.0", date = "2024-06-01")
  )
  sorted <- sort_state_collection(s, entries)
  expect_equal(vapply(sorted, `[[`, character(1), "version"),
               c("1.0.0", "0.9.0", "0.5.0"))
})

test_that("sort_state_collection coerces Date order_by values via format()", {
  s <- get_state_schema("data_history")
  entries <- list(
    list(date = as.Date("2024-06-01")),
    list(date = "2026-05-10"),       # mixed character + Date stays consistent
    list(date = as.Date("2025-12-01"))
  )
  sorted <- sort_state_collection(s, entries)
  # ISO-8601 string sort matches Date sort by construction.
  expect_equal(as.character(sorted[[1L]]$date), "2026-05-10")
  expect_equal(as.character(sorted[[3L]]$date), "2024-06-01")
})


# ==============================================================================
# Built-in schemas: shape sanity
# ==============================================================================

test_that("app_history schema is registered with the documented shape", {
  s <- get_state_schema("app_history")
  expect_equal(s$filename,        "phs-app-history.yml")
  expect_equal(s$collection_key,  "releases")
  expect_equal(s$entry_key,       "version")
  expect_equal(s$order_by,        "date")
  expect_setequal(s$required_fields, c("version", "date"))
})

test_that("data_history schema is registered with the documented shape", {
  s <- get_state_schema("data_history")
  expect_equal(s$filename,        "phs-data-history.yml")
  expect_equal(s$collection_key,  "updates")
  expect_equal(s$entry_key,       "date")
  expect_equal(s$order_by,        "date")
})


# ==============================================================================
# read_state_file: file I/O wrapper
# ==============================================================================

test_that("read_state_file returns an empty list when no file exists", {
  expect_equal(
    read_state_file(get_state_schema("app_history"),
                    path = file.path(tempdir(), "does-not-exist.yml")),
    list()
  )
})

test_that("read_state_file parses + validates + sorts in one call", {
  tmp <- tempfile(fileext = ".yml")
  writeLines(c(
    "schema_version: 1",
    "releases:",
    "  - version: '0.9.0'",
    "    date: 2025-12-01",
    "  - version: '1.0.0'",
    "    date: 2026-05-10"
  ), tmp)
  on.exit(unlink(tmp), add = TRUE)

  out <- read_state_file(get_state_schema("app_history"), path = tmp)
  expect_length(out, 2L)
  # Newest first.
  expect_equal(out[[1L]]$version, "1.0.0")
  expect_equal(out[[2L]]$version, "0.9.0")
})


# ==============================================================================
# write_state_entry: atomic append + dedup
# ==============================================================================

test_that("write_state_entry creates a new file when none exists", {
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  target <- file.path(dir, "phs-app-history.yml")

  out <- write_state_entry(
    get_state_schema("app_history"),
    list(version = "0.1.0", date = "2026-05-10"),
    path = target
  )
  expect_true(file.exists(target))
  expect_length(out, 1L)
  expect_equal(out[[1L]]$version, "0.1.0")

  # File round-trip.
  back <- read_state_file(get_state_schema("app_history"), path = target)
  expect_equal(back, out)
})

test_that("write_state_entry appends and re-sorts (newest first)", {
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  target <- file.path(dir, "phs-app-history.yml")

  s <- get_state_schema("app_history")
  write_state_entry(s, list(version = "0.1.0", date = "2026-01-01"), path = target)
  write_state_entry(s, list(version = "0.2.0", date = "2026-05-10"), path = target)

  out <- read_state_file(s, path = target)
  expect_equal(vapply(out, `[[`, character(1), "version"),
               c("0.2.0", "0.1.0"))
})

test_that("write_state_entry refuses duplicate entry-keys", {
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  target <- file.path(dir, "phs-app-history.yml")

  s <- get_state_schema("app_history")
  write_state_entry(s, list(version = "0.1.0", date = "2026-01-01"), path = target)
  expect_error(
    write_state_entry(s, list(version = "0.1.0", date = "2026-05-10"), path = target),
    "already exists"
  )
})


# ==============================================================================
# Public CRUD: app history
# ==============================================================================

test_that("phs_create_app_release writes and phs_read_app_history reads", {
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  target <- file.path(dir, "phs-app-history.yml")

  phs_create_app_release(
    version = "1.0.0", date = "2026-05-10",
    notes = "Initial.", path = target
  )
  history <- phs_read_app_history(path = target)
  expect_length(history, 1L)
  expect_equal(history[[1L]]$version, "1.0.0")
  expect_equal(history[[1L]]$notes,   "Initial.")
})

test_that("phs_read_app_release returns one entry by version (or NULL)", {
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  target <- file.path(dir, "phs-app-history.yml")

  phs_create_app_release(version = "1.0.0", date = "2026-05-10", path = target)
  phs_create_app_release(version = "1.1.0", date = "2026-06-10", path = target)

  expect_equal(phs_read_app_release("1.0.0", path = target)$version, "1.0.0")
  expect_null(phs_read_app_release("9.9.9", path = target))
})

test_that("phs_create_app_release validates inputs", {
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  target <- file.path(dir, "phs-app-history.yml")

  expect_error(
    phs_create_app_release(version = NULL, path = target),
    "version"
  )
  expect_error(
    phs_create_app_release(version = "1.0.0", date = "not-a-date", path = target),
    "could not be coerced to Date"
  )
})


# ==============================================================================
# Public CRUD: data history
# ==============================================================================

test_that("phs_create_data_release writes all optional fields", {
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  target <- file.path(dir, "phs-data-history.yml")

  phs_create_data_release(
    date           = "2026-05-10",
    period_covered = "Q1 2026",
    next_update    = "2026-08-12",
    sources        = c("SMR01", "NRS Mortality"),
    notes          = "Provisional.",
    path           = target
  )

  entry <- phs_read_data_release("2026-05-10", path = target)
  expect_equal(entry$period_covered, "Q1 2026")
  expect_equal(entry$next_update,    "2026-08-12")
  # YAML round-trip preserves source vector membership; the parser may
  # return it as a list, so compare by identity-of-content.
  expect_equal(unlist(entry$sources, use.names = FALSE),
               c("SMR01", "NRS Mortality"))
  expect_equal(entry$notes, "Provisional.")
})

test_that("phs_create_data_release sources must be character or NULL", {
  dir <- tempfile()
  dir.create(dir)
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  target <- file.path(dir, "phs-data-history.yml")
  expect_error(
    phs_create_data_release(date = "2026-05-10",
                              sources = list("a"),  # not character
                              path    = target),
    "must be a character vector"
  )
})


# ==============================================================================
# resolve_current_data_release
# ==============================================================================

test_that("resolve_current_data_release picks newest past-or-present entry", {
  history <- list(
    list(date = "2026-08-12", period_covered = "Q3 2026"),  # future
    list(date = "2026-05-10", period_covered = "Q2 2026"),  # current
    list(date = "2026-02-10", period_covered = "Q1 2026")   # past
  )
  current <- resolve_current_data_release(history, today = as.Date("2026-06-15"))
  expect_equal(current$period_covered, "Q2 2026")
})

test_that("resolve_current_data_release returns NULL when all entries are future", {
  history <- list(list(date = "2099-01-01"))
  expect_null(
    resolve_current_data_release(history, today = as.Date("2026-05-10"))
  )
})

test_that("resolve_current_data_release returns NULL on empty history", {
  expect_null(resolve_current_data_release(list()))
})


# ==============================================================================
# state_file_path / find_state_file: convention + escape hatches
# ==============================================================================
# State files live at `<getwd()>/meta/<filename>` by convention. There
# is no walk-up search - the location is fixed so deployment pipelines,
# CI scripts and human eyes all know where to look. Two escape hatches
# survive: an explicit `path` argument (read-only, mostly for tests),
# and a `getOption("phsshiny.<schema>_file")` override.

state_file_path <- phsshiny:::state_file_path

test_that("state_file_path returns <getwd()>/meta/<filename>", {
  s <- get_state_schema("app_history")
  expected <- file.path(getwd(), "meta", s$filename)
  expect_equal(state_file_path(s), expected)
})

test_that("find_state_file: explicit path wins", {
  s <- get_state_schema("app_history")
  tmp <- tempfile(fileext = ".yml")
  writeLines("schema_version: 1\nreleases: []", tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_equal(find_state_file(s, path = tmp), normalizePath(tmp))
})

test_that("find_state_file: option override beats the convention", {
  s <- get_state_schema("app_history")
  tmp <- tempfile(fileext = ".yml")
  writeLines("schema_version: 1\nreleases: []", tmp)
  on.exit(unlink(tmp), add = TRUE)

  # Set the override option for the duration of this test only.
  prev_opt <- options(phsshiny.app_history_file = tmp)
  on.exit(options(prev_opt), add = TRUE)

  expect_equal(find_state_file(s), normalizePath(tmp))
})

test_that("find_state_file: returns NULL when neither override nor convention path exists", {
  s <- get_state_schema("app_history")
  empty <- tempfile()
  dir.create(empty)
  on.exit(unlink(empty, recursive = TRUE), add = TRUE)

  # Pin the working directory to an empty tempdir for this test so the
  # conventional <getwd()>/meta/<filename> path doesn't exist. setwd()
  # returns the previous wd as a side effect; restore it on exit so the
  # test never leaks a directory change into subsequent tests.
  prev_wd <- setwd(empty)
  on.exit(setwd(prev_wd), add = TRUE)

  expect_null(find_state_file(s))
})

test_that("write_state_entry auto-creates the meta/ directory at the conventional location", {
  s <- get_state_schema("app_history")
  root <- tempfile()
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)

  prev_wd <- setwd(root)
  on.exit(setwd(prev_wd), add = TRUE)

  # No `path` -> uses the convention (meta/phs-app-history.yml).
  # The meta/ directory does NOT exist yet.
  expect_false(dir.exists(file.path(root, "meta")))
  write_state_entry(s, list(version = "0.1.0", date = "2026-05-10"))
  expect_true(dir.exists(file.path(root, "meta")))
  expect_true(file.exists(file.path(root, "meta", s$filename)))
})


# ==============================================================================
# Public API is reachable from outside the package
# ==============================================================================

# The generated about-the-application page instructs a reader to call these by
# name. A reader following that instruction must not meet an error saying the
# function does not exist.

test_that("the state helpers are reachable from outside the package", {
  exported <- getNamespaceExports("phsshiny")

  expect_true("phs_create_app_release"  %in% exported)
  expect_true("phs_read_app_history"    %in% exported)
  expect_true("phs_read_app_release"    %in% exported)
  expect_true("phs_create_data_release" %in% exported)
  expect_true("phs_read_data_history"   %in% exported)
  expect_true("phs_read_data_release"   %in% exported)
})

test_that("an application release can be written and read back by a consumer", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "phs-app-history.yml")

  phsshiny::phs_create_app_release("1.0.0", date = as.Date("2026-01-15"),
                                   notes = "First release", path = path)
  back <- phsshiny::phs_read_app_history(path = path)

  expect_length(back, 1L)
  expect_equal(back[[1]]$version, "1.0.0")
})
