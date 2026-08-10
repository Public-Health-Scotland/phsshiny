# A contract is written once, by a person. The sidecar and the dataset
# record are both generated from it rather than hand-written separately, so
# a tool reading either one is reading a translation of the same
# description, not a second guess at what the data looks like.

make_contract <- function() {
  phs_data_contract(
    name    = "Admissions",
    columns = list(
      year    = phs_data_column("gYear", required = TRUE),
      hb_name = phs_data_column("string", null = c("", "NA", "Not known"))
    ),
    grain              = "year",
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control("applied", method = "rounding to 5"),
    metadata           = phs_data_metadata(
      title       = "Admissions to hospital",
      description = "Annual hospital admissions by health board."
    )
  )
}

sidecar_of <- function(data_path) paste0(data_path, "-metadata.json")

test_that("the sidecar is written beside the data with the name the convention specifies", {
  dir       <- withr::local_tempdir()
  data_path <- file.path(dir, "admissions.csv")

  result <- write_contract_metadata(make_contract(), data_path)

  expect_equal(result, sidecar_of(data_path))
  expect_true(file.exists(sidecar_of(data_path)))
})

test_that("it carries the fixed context the standard requires", {
  dir       <- withr::local_tempdir()
  data_path <- file.path(dir, "admissions.csv")
  write_contract_metadata(make_contract(), data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)

  expect_equal(parsed[["@context"]], "http://www.w3.org/ns/csvw")
})

test_that("every column appears, in the same order as the contract", {
  dir <- withr::local_tempdir()
  ct <- phs_data_contract(
    name    = "Order",
    columns = list(
      third  = phs_data_column("string"),
      first  = phs_data_column("integer"),
      second = phs_data_column("number")
    ),
    grain              = "first",
    lowest_geography   = "not_applicable",
    disclosure_control = phs_disclosure_control("not_required")
  )
  data_path <- file.path(dir, "order.csv")
  write_contract_metadata(ct, data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)
  column_names <- vapply(parsed$tableSchema$columns, function(col) col$name, character(1))

  expect_equal(column_names, c("third", "first", "second"))
})

test_that("each column type maps to the standard's own type name", {
  dir <- withr::local_tempdir()
  ct <- phs_data_contract(
    name    = "Types",
    columns = list(
      a = phs_data_column("integer"),
      b = phs_data_column("number"),
      c = phs_data_column("string"),
      d = phs_data_column("date"),
      e = phs_data_column("datetime"),
      f = phs_data_column("boolean"),
      g = phs_data_column("gYear")
    ),
    grain              = "a",
    lowest_geography   = "not_applicable",
    disclosure_control = phs_disclosure_control("not_required")
  )
  data_path <- file.path(dir, "types.csv")
  write_contract_metadata(ct, data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)
  datatypes <- vapply(parsed$tableSchema$columns, function(col) col$datatype, character(1))

  # These are the standard's own built-in datatype names, checked
  # directly against the standard rather than against this package's
  # own mapping table, so a wrong mapping here would fail the test.
  expect_equal(
    datatypes,
    c("integer", "number", "string", "date", "datetime", "boolean", "gYear")
  )
})

test_that("a column's required flag and its null markers are carried through", {
  dir       <- withr::local_tempdir()
  data_path <- file.path(dir, "admissions.csv")
  write_contract_metadata(make_contract(), data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)
  cols <- parsed$tableSchema$columns

  expect_true(cols[[1]]$required)
  expect_false(cols[[2]]$required)
  expect_equal(unlist(cols[[2]]$null), c("", "NA", "Not known"))
})

test_that("a single-column grain appears as the standard's primary key property", {
  dir       <- withr::local_tempdir()
  data_path <- file.path(dir, "admissions.csv")
  write_contract_metadata(make_contract(), data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)

  expect_equal(parsed$tableSchema$primaryKey, "year")
})

test_that("a composite grain appears as a list", {
  dir <- withr::local_tempdir()
  ct <- phs_data_contract(
    name    = "Composite",
    columns = list(
      year    = phs_data_column("gYear"),
      hb_name = phs_data_column("string")
    ),
    grain              = c("year", "hb_name"),
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control("not_required")
  )
  data_path <- file.path(dir, "composite.csv")
  write_contract_metadata(ct, data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)

  expect_equal(unlist(parsed$tableSchema$primaryKey), c("year", "hb_name"))
})

test_that("a grain of not_applicable produces no primary key property at all", {
  dir <- withr::local_tempdir()
  ct <- phs_data_contract(
    name    = "NoKey",
    columns = list(event = phs_data_column("string")),
    grain              = "not_applicable",
    lowest_geography   = "not_applicable",
    disclosure_control = phs_disclosure_control("not_applicable")
  )
  data_path <- file.path(dir, "no-key.csv")
  write_contract_metadata(ct, data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)

  expect_false("primaryKey" %in% names(parsed$tableSchema))
})

test_that("the title and description appear under the descriptive vocabulary's terms", {
  dir       <- withr::local_tempdir()
  data_path <- file.path(dir, "admissions.csv")
  write_contract_metadata(make_contract(), data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)

  expect_equal(parsed[["dc:title"]], "Admissions to hospital")
  expect_equal(parsed[["dc:description"]], "Annual hospital admissions by health board.")
})

test_that("the three minted terms appear as full addresses, not short names", {
  dir <- withr::local_tempdir()
  ct <- phs_data_contract(
    name    = "Admissions",
    columns = list(year = phs_data_column("gYear")),
    grain              = "year",
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control(
      "applied", method = "rounding to 5", date = as.Date("2023-08-23")
    ),
    accreditation = phs_accreditation(
      "official_statistics", issuer = "Office for Statistics Regulation"
    )
  )
  data_path <- file.path(dir, "admissions.csv")
  write_contract_metadata(ct, data_path)

  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)

  expect_equal(
    parsed[["https://publichealthscotland.scot/ns/data-contract#lowest_geography"]],
    "S08"
  )
  expect_equal(
    parsed[["https://publichealthscotland.scot/ns/data-contract#disclosure_control"]]$status,
    "applied"
  )
  expect_equal(
    parsed[["https://publichealthscotland.scot/ns/data-contract#accreditation"]]$designation,
    "official_statistics"
  )
  # No short prefix is declared for these terms anywhere in the file,
  # only the full addresses above.
  expect_false(any(grepl("^phs:", names(parsed))))
})

test_that(
  "the dataset record carries name, description, identifier, licence, coverage and sources",
  {
    ct <- phs_data_contract(
      name    = "Admissions",
      columns = list(year = phs_data_column("gYear")),
      grain              = "year",
      lowest_geography   = "S08",
      disclosure_control = phs_disclosure_control("not_required"),
      metadata           = phs_data_metadata(
        title       = "Admissions to hospital",
        description = "Annual hospital admissions by health board.",
        identifier  = "phs-admissions",
        licence     = "Open Government Licence v3.0",
        coverage    = "Financial years 2018/19 to 2022/23, all health boards",
        sources     = list(
          phs_data_source("SMR01", scheme = "phs.ndc", contribution = "subject"),
          phs_data_source("S08", scheme = "phs.geography", contribution = "lookup")
        )
      )
    )

    record <- contract_as_dataset_record(ct)

    expect_equal(record[["dc:title"]], "Admissions to hospital")
    expect_equal(record[["dc:description"]], "Annual hospital admissions by health board.")
    expect_equal(record[["dc:identifier"]], "phs-admissions")
    expect_equal(record[["dc:license"]], "Open Government Licence v3.0")
    expect_equal(
      record[["dc:coverage"]],
      "Financial years 2018/19 to 2022/23, all health boards"
    )
    expect_length(record[["dc:source"]], 2)
    expect_equal(record[["dc:source"]][[1]]$value, "SMR01")
    expect_equal(record[["dc:source"]][[1]]$contribution, "subject")
    expect_equal(record[["dc:source"]][[2]]$scheme, "phs.geography")

    # The record's whole purpose is to be serialised, so it must
    # actually survive that.
    expect_no_error(jsonlite::toJSON(record, auto_unbox = TRUE))
  }
)

test_that("the dataset record falls back to the contract's own name when there is no metadata", {
  ct <- phs_data_contract(
    name    = "Admissions",
    columns = list(year = phs_data_column("gYear")),
    grain              = "year",
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control("not_required")
  )

  record <- contract_as_dataset_record(ct)

  expect_equal(record[["dc:title"]], "Admissions")
  expect_false("dc:description" %in% names(record))
})

test_that("writing the sidecar twice gives a byte-identical file", {
  dir       <- withr::local_tempdir()
  ct        <- make_contract()
  data_path <- file.path(dir, "admissions.csv")

  write_contract_metadata(ct, data_path)
  first <- readLines(sidecar_of(data_path))

  write_contract_metadata(ct, data_path)
  second <- readLines(sidecar_of(data_path))

  expect_identical(first, second)
})

test_that("a contract with no metadata still produces a valid sidecar", {
  dir <- withr::local_tempdir()
  ct <- phs_data_contract(
    name    = "Admissions",
    columns = list(year = phs_data_column("gYear")),
    grain              = "year",
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control("not_required")
  )
  data_path <- file.path(dir, "admissions.csv")

  write_contract_metadata(ct, data_path)
  parsed <- jsonlite::fromJSON(sidecar_of(data_path), simplifyVector = FALSE)

  expect_equal(parsed[["@context"]], "http://www.w3.org/ns/csvw")
  expect_false("dc:title" %in% names(parsed))
  expect_false("dc:description" %in% names(parsed))
  expect_equal(
    parsed[["https://publichealthscotland.scot/ns/data-contract#lowest_geography"]],
    "S08"
  )
})
