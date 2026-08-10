# Drafting a contract from a dataset that already exists means an author
# does not have to describe every column by hand before a contract can
# exist at all. These tests check what the drafter reads from the data
# (column types, whether a column allows a missing value, a proposed
# grain) and what it deliberately leaves for a person to answer.

fill_blank <- function(path, key_line, value) {
  lines <- readLines(path)
  lines <- sub(paste0(key_line, ": ''"), paste0(key_line, ": ", value),
               lines, fixed = TRUE)
  writeLines(lines, path)
}

test_that("each R column type is mapped to the contract type that describes it", {
  dir <- withr::local_tempdir()
  data <- data.frame(
    int_col  = 1:3,
    num_col  = c(1.1, 2.2, 3.3),
    chr_col  = c("a", "b", "c"),
    fct_col  = factor(c("x", "y", "z")),
    date_col = as.Date(c("2023-01-01", "2023-01-02", "2023-01-03")),
    dt_col   = as.POSIXct(
      c("2023-01-01 00:00:00", "2023-01-01 01:00:00", "2023-01-01 02:00:00"),
      tz = "UTC"
    ),
    bool_col = c(TRUE, FALSE, TRUE),
    stringsAsFactors = FALSE
  )
  path <- file.path(dir, "types.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_equal(parsed$columns$int_col$type, "integer")
  expect_equal(parsed$columns$num_col$type, "number")
  expect_equal(parsed$columns$chr_col$type, "string")
  expect_equal(parsed$columns$fct_col$type, "string")
  expect_equal(parsed$columns$date_col$type, "date")
  expect_equal(parsed$columns$dt_col$type, "datetime")
  expect_equal(parsed$columns$bool_col$type, "boolean")
})

test_that("a column holding missing values is written as permitting them", {
  dir <- withr::local_tempdir()
  data <- data.frame(id = 1:3, note = c("a", NA, "c"), stringsAsFactors = FALSE)
  path <- file.path(dir, "missing.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_false(isTRUE(parsed$columns$note$required))
})

test_that("a column holding no missing values is written as refusing them", {
  dir <- withr::local_tempdir()
  data <- data.frame(id = 1:3, note = c("a", NA, "c"), stringsAsFactors = FALSE)
  path <- file.path(dir, "missing.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_true(isTRUE(parsed$columns$id$required))
})

test_that("a grain is proposed for a dataset that has one", {
  dir <- withr::local_tempdir()
  # Neither year nor hb nor value identifies a row alone, since each has
  # repeated values, but year and hb together do.
  data <- data.frame(
    year  = c(2023L, 2023L, 2024L, 2024L),
    hb    = c("A", "B", "A", "B"),
    value = c(10, 20, 10, 20)
  )
  path <- file.path(dir, "grain.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_equal(unlist(parsed$grain), c("year", "hb"))
})

test_that("not_applicable is written for a dataset with duplicate rows", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023, 2023), hb = c("A", "A"), value = c(10, 10))
  path <- file.path(dir, "dup.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_equal(parsed$grain, "not_applicable")
})

test_that("a proposed grain is written with a comment saying it was inferred", {
  dir <- withr::local_tempdir()
  # Neither year nor hb identifies a row alone, but year and hb together
  # do, so a real grain (not "not_applicable") is proposed here.
  data <- data.frame(
    year  = c(2023L, 2023L, 2024L, 2024L),
    hb    = c("A", "B", "A", "B"),
    value = c(10, 20, 10, 20)
  )
  path <- file.path(dir, "grain-comment.contract.yml")

  draft_data_contract(data, path)
  lines <- readLines(path)
  grain_at <- which(lines == "grain:")

  expect_length(grain_at, 1)
  expect_true(grepl("^#", lines[grain_at - 1]))
  expect_true(any(grepl("inferred", lines, fixed = TRUE) & grepl("^#", lines)))
})

test_that("not_applicable is written with no caveat comment, since it is not a guess", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023, 2023), hb = c("A", "A"), value = c(10, 10))
  path <- file.path(dir, "dup-no-comment.contract.yml")

  draft_data_contract(data, path)
  lines <- readLines(path)
  grain_at <- which(grepl("^grain:", lines))

  expect_length(grain_at, 1)
  expect_false(grepl("^#", lines[grain_at - 1]))
})

test_that("the two answers a machine cannot know are left blank, each under a comment", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L), hb = c("A", "B"), stringsAsFactors = FALSE)
  path <- file.path(dir, "blanks.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)
  lines <- readLines(path)

  expect_identical(parsed$lowest_geography, "")
  expect_identical(parsed$disclosure_control$status, "")
  expect_true(any(grepl("geography", lines, ignore.case = TRUE) & grepl("^#", lines)))
  expect_true(any(grepl("disclosure control", lines, ignore.case = TRUE) & grepl("^#", lines)))
})

test_that("a file with lowest_geography still blank is refused, naming it", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L), hb = c("A", "B"), stringsAsFactors = FALSE)
  path <- file.path(dir, "geo-blank.contract.yml")
  draft_data_contract(data, path)

  fill_blank(path, "  status", "not_required")

  # phs_data_contract() itself also refuses an empty lowest_geography
  # (with the unrelated message "'lowest_geography' cannot be empty or
  # NA"), so matching on the word "lowest_geography" alone would still
  # pass even if the file-reading check this test protects were
  # deleted. The exact wording below only comes from that check.
  expect_error(
    read_data_contract(path),
    "missing an answer for 'lowest_geography'",
    fixed = TRUE
  )
})

test_that("a file with disclosure_control still blank is refused, naming it", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L), hb = c("A", "B"), stringsAsFactors = FALSE)
  path <- file.path(dir, "disclosure-blank.contract.yml")
  draft_data_contract(data, path)

  fill_blank(path, "lowest_geography", "not_applicable")

  expect_error(read_data_contract(path), "disclosure_control")
})

test_that("a column holding no values at all is written with a blank type", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L), empty = c(NA, NA), stringsAsFactors = FALSE)
  path <- file.path(dir, "empty-column.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_identical(parsed$columns$empty$type, "")
})

test_that("the blank type is written with a comment naming the column", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L), empty = c(NA, NA), stringsAsFactors = FALSE)
  path <- file.path(dir, "empty-column-prompt.contract.yml")

  draft_data_contract(data, path)
  lines <- readLines(path)

  expect_true(any(grepl("empty", lines, fixed = TRUE) & grepl("^\\s*#", lines)))
})

test_that("a file with a blank column type is refused on read, naming the column", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L), empty = c(NA, NA), stringsAsFactors = FALSE)
  # The path deliberately avoids the word "empty" so the assertion below
  # cannot be satisfied by the fixture's own naming. Every rebuild error
  # is also wrapped with "(column 'empty')" regardless of which check
  # inside it fired, so matching the column name alone would not isolate
  # this check either. The phrase matched here is only produced by the
  # blank-type check itself.
  path <- file.path(dir, "blank-type-refused.contract.yml")
  draft_data_contract(data, path)

  fill_blank(path, "lowest_geography", "not_applicable")
  fill_blank(path, "  status", "not_required")

  expect_error(
    read_data_contract(path),
    "is missing a type for column 'empty'",
    fixed = TRUE
  )
})

test_that("filling in a blank column type lets the file be read successfully", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L), empty = c(NA, NA), stringsAsFactors = FALSE)
  path <- file.path(dir, "empty-column-filled.contract.yml")
  draft_data_contract(data, path)

  fill_blank(path, "    type", "string")
  fill_blank(path, "lowest_geography", "not_applicable")
  fill_blank(path, "  status", "not_required")

  ct <- read_data_contract(path)

  expect_s3_class(ct, "phs_data_contract")
  expect_equal(ct$columns$empty$type, "string")
})

test_that("a column with no rows keeps its declared type rather than being left blank", {
  dir <- withr::local_tempdir()
  # A zero-row data frame still declares a storage type per column (here
  # integer and character), which is a real fact about the column, not
  # a guess made in the absence of any values.
  data <- data.frame(id = integer(0), name = character(0), stringsAsFactors = FALSE)
  path <- file.path(dir, "zero-row.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_equal(parsed$columns$id$type, "integer")
  expect_equal(parsed$columns$name$type, "string")
})

test_that("a column that has rows, all of them missing, is still left blank", {
  dir <- withr::local_tempdir()
  data <- data.frame(id = 1:3, empty = c(NA, NA, NA), stringsAsFactors = FALSE)
  path <- file.path(dir, "rows-all-missing.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_identical(parsed$columns$empty$type, "")
})

test_that("filling both blanks in lets the file be read successfully", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L), hb = c("A", "B"), stringsAsFactors = FALSE)
  path <- file.path(dir, "filled.contract.yml")
  draft_data_contract(data, path)

  fill_blank(path, "lowest_geography", "not_applicable")
  fill_blank(path, "  status", "not_required")

  ct <- read_data_contract(path)

  expect_s3_class(ct, "phs_data_contract")
  expect_equal(ct$lowest_geography, "not_applicable")
  expect_equal(ct$disclosure_control$status, "not_required")
})

test_that("a contract drafted from data passes its own check against that data", {
  dir <- withr::local_tempdir()
  # hb's last entry is an empty string rather than NA, the ordinary shape
  # a blank cell takes once read.csv() has loaded it. A drafted contract
  # must not declare such a column required, or it fails the very check
  # it was just drafted to pass.
  data <- data.frame(
    year = c(2023L, 2023L, 2024L, 2024L),
    hb   = c("A", "B", "A", ""),
    n    = c(1L, 2L, 3L, 4L),
    stringsAsFactors = FALSE
  )
  path <- file.path(dir, "roundtrip.contract.yml")
  draft_data_contract(data, path)

  fill_blank(path, "lowest_geography", "not_applicable")
  fill_blank(path, "  status", "not_required")

  ct <- read_data_contract(path)

  expect_length(check_data_contract(data, ct), 0)
})

test_that("a name is derived from the path when none is given", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L))
  path <- file.path(dir, "hospital_admissions.contract.yml")

  draft_data_contract(data, path)
  parsed <- yaml::read_yaml(path)

  expect_equal(parsed$name, "hospital admissions")
})

test_that("an explicit name overrides the one derived from the path", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L))
  path <- file.path(dir, "admissions.contract.yml")

  draft_data_contract(data, path, name = "Hospital Admissions")
  parsed <- yaml::read_yaml(path)

  expect_equal(parsed$name, "Hospital Admissions")
})

test_that("draft_data_contract returns the path it wrote to, invisibly", {
  dir <- withr::local_tempdir()
  data <- data.frame(year = c(2023L, 2024L))
  path <- file.path(dir, "invisible.contract.yml")

  expect_invisible(draft_data_contract(data, path))
  expect_equal(draft_data_contract(data, path), path)
})

# Comparing two versions of a contract finds what changed between them, so
# a producer does not have to describe a change by hand for it to be
# caught. Each version below starts from the same three-column contract
# and changes exactly one thing, so a test can check both which change was
# found and the severity it was given without the two being confused with
# each other.

base_contract <- function(...) {
  # A plain top-level override rather than utils::modifyList(). modifyList()
  # merges a named list such as `columns` key-by-key against the default,
  # so a test naming a shorter `columns` list to drop a column would find
  # the dropped column merged straight back in. Replacing the whole named
  # element is what lets a test change exactly one thing.
  args <- list(
    name    = "Admissions",
    columns = list(
      year    = phs_data_column("integer", required = TRUE),
      hb_name = phs_data_column("string",  required = TRUE,
                                description = "Health board of treatment"),
      n       = phs_data_column("integer")
    ),
    grain              = c("year", "hb_name"),
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control("not_required")
  )
  overrides <- list(...)
  for (field_name in names(overrides)) {
    args[[field_name]] <- overrides[[field_name]]
  }
  do.call(phs_data_contract, args)
}

test_that("a column removed between the old and new contracts is a breaking removal", {
  old <- base_contract()
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment")
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_removed")
  expect_equal(found[[1]]$column, "n")
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a column added between the old and new contracts is an informational addition", {
  old <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment")
  ))
  new <- base_contract()

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_added")
  expect_equal(found[[1]]$column, "n")
  expect_equal(found[[1]]$severity, "informational")
})

test_that("a column whose type differs is a breaking type change", {
  old <- base_contract()
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment"),
    n       = phs_data_column("number")
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_type_changed")
  expect_equal(found[[1]]$column, "n")
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a column that stops permitting a missing value is a breaking required change", {
  old <- base_contract()
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment"),
    n       = phs_data_column("integer", required = TRUE)
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_required_changed")
  expect_equal(found[[1]]$column, "n")
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a column that starts permitting a missing value is an informational required change", {
  old <- base_contract()
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = FALSE,
                              description = "Health board of treatment"),
    n       = phs_data_column("integer")
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_required_changed")
  expect_equal(found[[1]]$column, "hb_name")
  expect_equal(found[[1]]$severity, "informational")
})

test_that("a grain that differs is a breaking change, not about any one column", {
  old <- base_contract()
  new <- base_contract(grain = "year")

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "grain_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a lowest geography that is finer than before is a breaking change", {
  old <- base_contract(lowest_geography = "S08")
  new <- base_contract(lowest_geography = "S01")

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "lowest_geography_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a lowest geography that is coarser than before is an informational change", {
  old <- base_contract(lowest_geography = "S01")
  new <- base_contract(lowest_geography = "S08")

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "lowest_geography_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "informational")
})

test_that("a lowest geography value outside the known order is treated as unknown, not guessed", {
  # "not_applicable" is a valid lowest_geography value (see
  # phs_data_contract()'s own documentation) but is not one of the levels
  # geography_change_severity() can place in order, so a change to or from
  # it cannot be read as moving finer or coarser either way.
  to_unknown <- compare_data_contracts(
    base_contract(lowest_geography = "S08"),
    base_contract(lowest_geography = "not_applicable")
  )
  from_unknown <- compare_data_contracts(
    base_contract(lowest_geography = "not_applicable"),
    base_contract(lowest_geography = "S08")
  )

  expect_equal(to_unknown[[1]]$severity, "informational")
  expect_equal(from_unknown[[1]]$severity, "informational")
})

test_that("a description that differs is an informational description change", {
  old <- base_contract()
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of residence"),
    n       = phs_data_column("integer")
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_description_changed")
  expect_equal(found[[1]]$column, "hb_name")
  expect_equal(found[[1]]$severity, "informational")
})

test_that("two identical contracts report no changes", {
  expect_length(compare_data_contracts(base_contract(), base_contract()), 0)
})

test_that("a renamed column is reported as one removal and one addition, not a rename", {
  # Grain is pinned to "year" on both sides, present under that name in
  # every version, so the only difference between old and new is the
  # column rename itself, not a second, unrelated grain change.
  old <- base_contract(grain = "year")
  new <- base_contract(
    columns = list(
      year        = phs_data_column("integer", required = TRUE),
      board_name  = phs_data_column("string",  required = TRUE,
                                    description = "Health board of treatment"),
      n           = phs_data_column("integer")
    ),
    grain = "year"
  )

  found <- compare_data_contracts(old, new)
  changes_by_column <- stats::setNames(
    vapply(found, function(x) x$change, character(1)),
    vapply(found, function(x) x$column, character(1))
  )

  expect_length(found, 2)
  expect_equal(changes_by_column[["hb_name"]], "column_removed")
  expect_equal(changes_by_column[["board_name"]], "column_added")
})

test_that("a disclosure control statement that differs is a breaking change", {
  old <- base_contract()
  new <- base_contract(
    disclosure_control = phs_disclosure_control("applied", method = "rounding to 5")
  )

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "disclosure_control_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("gaining an accreditation is an informational change", {
  old <- base_contract()
  new <- base_contract(accreditation = phs_accreditation("official_statistics"))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "accreditation_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "informational")
})

test_that("losing an accreditation entirely is a breaking change", {
  old <- base_contract(accreditation = phs_accreditation("official_statistics"))
  new <- base_contract()

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "accreditation_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("moving to a weaker accreditation designation is a breaking change", {
  old <- base_contract(accreditation = phs_accreditation("accredited_official_statistics"))
  new <- base_contract(accreditation = phs_accreditation("official_statistics_in_development"))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "accreditation_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a column's lookup losing a value is a breaking change", {
  old <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment",
                              lookup = c("A", "B", "C")),
    n       = phs_data_column("integer")
  ))
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment",
                              lookup = c("A", "B")),
    n       = phs_data_column("integer")
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_lookup_changed")
  expect_equal(found[[1]]$column, "hb_name")
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a column's lookup gaining a value is an informational change", {
  old <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment",
                              lookup = c("A", "B")),
    n       = phs_data_column("integer")
  ))
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment",
                              lookup = c("A", "B", "C")),
    n       = phs_data_column("integer")
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_lookup_changed")
  expect_equal(found[[1]]$column, "hb_name")
  expect_equal(found[[1]]$severity, "informational")
})

test_that("a lookup that both loses and gains a value in the same column reports both", {
  old <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment",
                              lookup = c("A", "B")),
    n       = phs_data_column("integer")
  ))
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment",
                              lookup = c("A", "C")),
    n       = phs_data_column("integer")
  ))

  found <- compare_data_contracts(old, new)
  severities <- vapply(found, function(x) x$severity, character(1))

  expect_length(found, 2)
  expect_true(all(vapply(found, function(x) x$change, character(1)) == "column_lookup_changed"))
  expect_true(all(vapply(found, function(x) x$column, character(1)) == "hb_name"))
  expect_setequal(severities, c("breaking", "informational"))
})

test_that("a lookup replacing no restriction is breaking, dropping one back out is informational", {
  # lookup = NULL means every value is allowed, so adding a fixed list
  # narrows what was previously unrestricted, and dropping a fixed list
  # widens it back out. Neither case is a plain "loses one value, gains
  # one value" comparison, which is why it is exercised on its own.
  unrestricted <- base_contract()
  restricted <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment",
                              lookup = c("A", "B")),
    n       = phs_data_column("integer")
  ))

  narrowed <- compare_data_contracts(unrestricted, restricted)
  widened  <- compare_data_contracts(restricted, unrestricted)

  expect_length(narrowed, 1)
  expect_length(widened, 1)
  expect_equal(narrowed[[1]]$severity, "breaking")
  expect_equal(widened[[1]]$severity, "informational")
})

test_that("a column's null markers differing is a breaking change", {
  old <- base_contract()
  new <- base_contract(columns = list(
    year    = phs_data_column("integer", required = TRUE),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment",
                              null = c("", "Not known")),
    n       = phs_data_column("integer")
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_null_changed")
  expect_equal(found[[1]]$column, "hb_name")
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("columns reordered with nothing else different is a single breaking change", {
  old <- base_contract()
  new <- base_contract(columns = list(
    n       = phs_data_column("integer"),
    hb_name = phs_data_column("string",  required = TRUE,
                              description = "Health board of treatment"),
    year    = phs_data_column("integer", required = TRUE)
  ))

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_order_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a reorder is not reported separately when a column was also removed", {
  # Grain is pinned to "hb_name" alone on both sides, so removing "year"
  # as a column does not also change the grain and add a second,
  # unrelated difference to what this test is checking.
  old <- base_contract(grain = "hb_name")
  new <- base_contract(
    columns = list(
      hb_name = phs_data_column("string",  required = TRUE,
                                description = "Health board of treatment"),
      n       = phs_data_column("integer")
    ),
    grain = "hb_name"
  )

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "column_removed")
})

test_that("something that is not a contract is reported clearly", {
  expect_error(compare_data_contracts("not a contract", base_contract()), "phs_data_contract")
  expect_error(compare_data_contracts(base_contract(), "not a contract"), "phs_data_contract")
})

test_that("gaining a conforms_to claim is a breaking change", {
  old <- base_contract()
  new <- base_contract(
    conforms_to = "https://code.statisticsauthority.gov.uk/the-code/"
  )

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "conforms_to_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("losing a conforms_to claim is a breaking change", {
  old <- base_contract(
    conforms_to = "https://code.statisticsauthority.gov.uk/the-code/"
  )
  new <- base_contract()

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "conforms_to_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("swapping a conforms_to claim for a different one is a breaking change", {
  old <- base_contract(
    conforms_to = "https://code.statisticsauthority.gov.uk/the-code/"
  )
  new <- base_contract(
    conforms_to = "https://www.opendata.nhs.scot/"
  )

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "conforms_to_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("gaining a legal_basis claim is a breaking change", {
  old <- base_contract()
  new <- base_contract(
    legal_basis = "http://www.legislation.gov.uk/id/ukpga/2007/18"
  )

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "legal_basis_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("losing a legal_basis claim is a breaking change", {
  old <- base_contract(
    legal_basis = "http://www.legislation.gov.uk/id/ukpga/2007/18"
  )
  new <- base_contract()

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "legal_basis_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("swapping a legal_basis claim for a different one is a breaking change", {
  old <- base_contract(
    legal_basis = "http://www.legislation.gov.uk/id/ukpga/2007/18"
  )
  new <- base_contract(
    legal_basis = "http://www.legislation.gov.uk/id/ukpga/2000/8"
  )

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "legal_basis_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "breaking")
})

test_that("a contract's name changing is an informational change", {
  old <- base_contract(name = "Admissions")
  new <- base_contract(name = "Hospital Admissions")

  found <- compare_data_contracts(old, new)

  expect_length(found, 1)
  expect_equal(found[[1]]$change, "name_changed")
  expect_true(is.na(found[[1]]$column))
  expect_equal(found[[1]]$severity, "informational")
})
