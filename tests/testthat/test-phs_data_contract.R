# A contract describes a data product. It says what the columns are, what one
# row represents, the finest geography the product may be shown at, and
# whether disclosure control was applied. It holds no data, so it can be
# written and read without touching the dataset itself.

test_that("a contract holds the shape of a product", {
  ct <- phs_data_contract(
    name    = "Hospital admissions",
    columns = list(
      year    = phs_data_column("gYear"),
      hb_name = phs_data_column("string", required = TRUE,
                                description = "Health board of treatment"),
      n       = phs_data_column("integer")
    ),
    grain              = c("year", "hb_name"),
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control("applied", method = "rounding to 5")
  )

  expect_s3_class(ct, "phs_data_contract")
  expect_equal(names(ct$columns), c("year", "hb_name", "n"))
  expect_equal(ct$grain, c("year", "hb_name"))
  expect_equal(ct$lowest_geography, "S08")
  expect_equal(ct$version, 1L)
})

test_that("a contract requires the lowest level of geography", {
  expect_error(
    phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                      grain = "x",
                      disclosure_control = phs_disclosure_control("not_required")),
    "lowest_geography"
  )
})

test_that("a contract requires a disclosure control statement", {
  expect_error(
    phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                      grain = "x", lowest_geography = "not_applicable"),
    "disclosure_control"
  )
})

test_that("a product with no geography says so rather than staying silent", {
  ct <- phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                          grain = "x", lowest_geography = "not_applicable",
                          disclosure_control = phs_disclosure_control("not_required"))

  expect_equal(ct$lowest_geography, "not_applicable")
})

test_that("a contract requires the grain to name real columns", {
  expect_error(
    phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                      grain = "missing_column", lowest_geography = "not_applicable",
                      disclosure_control = phs_disclosure_control("not_required")),
    "missing_column"
  )
})

test_that("a product with no natural grain says so", {
  ct <- phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                          grain = "not_applicable",
                          lowest_geography = "not_applicable",
                          disclosure_control = phs_disclosure_control("not_required"))

  expect_equal(ct$grain, "not_applicable")
})

test_that("naming a real column not_applicable alongside a grain is refused", {
  expect_error(
    phs_data_contract("A",
                      columns = list(not_applicable = phs_data_column("integer")),
                      grain = "not_applicable",
                      lowest_geography = "not_applicable",
                      disclosure_control = phs_disclosure_control("not_required")),
    "not_applicable"
  )
})

test_that("a column accepts the supported types and rejects others", {
  for (ty in c("integer", "number", "string", "date", "datetime",
               "boolean", "gYear")) {
    expect_equal(phs_data_column(ty)$type, ty)
  }
  expect_error(phs_data_column("blob"), "blob")
})

test_that("a column permits missing values unless it says otherwise", {
  expect_false(phs_data_column("integer")$required)
  expect_true(phs_data_column("integer", required = TRUE)$required)
})

test_that("a column may list several strings that count as missing", {
  col <- phs_data_column("string", null = c("", "NA", "Not known"))

  expect_equal(col$null, c("", "NA", "Not known"))
})

test_that("disclosure control accepts the three answers and rejects others", {
  expect_equal(phs_disclosure_control("applied", method = "rounding")$status,
               "applied")
  expect_equal(phs_disclosure_control("not_required")$status, "not_required")
  expect_equal(phs_disclosure_control("not_applicable")$status, "not_applicable")
  expect_error(phs_disclosure_control("maybe"), "maybe")
})

test_that("saying disclosure control was applied requires saying how", {
  expect_error(phs_disclosure_control("applied"), "method")
})

test_that("a source records the register its code belongs to", {
  src <- phs_data_source("SMR01", scheme = "phs.ndc", contribution = "subject",
                         label = "General acute inpatient and day case")

  expect_s3_class(src, "phs_data_source")
  expect_equal(src$value, "SMR01")
  expect_equal(src$scheme, "phs.ndc")
})

test_that("a source without a scheme is refused", {
  expect_error(
    phs_data_source("SMR01", contribution = "subject"),
    "scheme"
  )
})

test_that("a source records what part it played", {
  expect_equal(
    phs_data_source("CHI", scheme = "phs.ndc", contribution = "linkage")$contribution,
    "linkage"
  )
  expect_error(
    phs_data_source("CHI", scheme = "phs.ndc", contribution = "helper"),
    "helper"
  )
})

test_that("metadata accepts the accepted field names", {
  m <- phs_data_metadata(
    title      = "General acute inpatient and day case",
    identifier = "phs-admissions-linked",
    frequency  = "Quarterly"
  )

  expect_s3_class(m, "phs_data_metadata")
  expect_equal(m$identifier, "phs-admissions-linked")
})

test_that("metadata rejects a field it does not recognise", {
  expect_error(phs_data_metadata(favourite_colour = "blue"), "favourite_colour")
})

test_that("metadata carries several sources", {
  m <- phs_data_metadata(
    title   = "Hospital admissions with demographic detail",
    sources = list(
      phs_data_source("SMR01", scheme = "phs.ndc", contribution = "subject"),
      phs_data_source("CHI",   scheme = "phs.ndc", contribution = "linkage")
    )
  )

  expect_length(m$sources, 2L)
  expect_equal(m$sources[[2]]$contribution, "linkage")
})

test_that("sources must be source records rather than bare strings", {
  expect_error(
    phs_data_metadata(sources = list("SMR01", "CHI")),
    "phs_data_source"
  )
})

test_that("an accreditation records who conferred it and when", {
  acc <- phs_accreditation("accredited_official_statistics",
                           issuer = "Office for Statistics Regulation",
                           date   = as.Date("2026-03-01"))

  expect_s3_class(acc, "phs_accreditation")
  expect_equal(acc$designation, "accredited_official_statistics")
})

test_that("an accreditation rejects a designation that is not one of the four", {
  expect_error(phs_accreditation("gold_standard"), "gold_standard")
})

test_that("a contract may carry a descriptive record and a conformance claim", {
  ct <- phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                          grain = "x", lowest_geography = "not_applicable",
                          disclosure_control = phs_disclosure_control("not_required"),
                          metadata = phs_data_metadata(identifier = "SMR01"),
                          conforms_to = "https://code.statisticsauthority.gov.uk/the-code/",
                          legal_basis = "http://www.legislation.gov.uk/id/ukpga/2007/18")

  expect_equal(ct$metadata$identifier, "SMR01")
  expect_equal(ct$legal_basis, "http://www.legislation.gov.uk/id/ukpga/2007/18")
})

test_that("a contract carries an accreditation and reads its designation back", {
  ct <- phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                          grain = "x", lowest_geography = "not_applicable",
                          disclosure_control = phs_disclosure_control("not_required"),
                          accreditation = phs_accreditation("official_statistics"))

  expect_s3_class(ct$accreditation, "phs_accreditation")
  expect_equal(ct$accreditation$designation, "official_statistics")
})

test_that("'not_applicable' in grain must stand alone", {
  # Matched against wording found only in this specific error, not the
  # bare word "not_applicable" on its own. If this check were removed,
  # phs_data_contract() would fall through to the later check that
  # 'grain' names real columns, which raises a different error that
  # also happens to contain the literal text "not_applicable" (since
  # that is not one of the columns here). Matching on the bare word
  # would pass against either error, so it would not actually prove
  # this specific check ran.
  expect_error(
    phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                      grain = c("not_applicable", "x"),
                      lowest_geography = "not_applicable",
                      disclosure_control = phs_disclosure_control("not_required")),
    "alongside column names"
  )
})

test_that("a contract rejects the same column named twice in grain", {
  expect_error(
    phs_data_contract(
      "A",
      columns = list(x = phs_data_column("integer"), y = phs_data_column("integer")),
      grain = c("x", "x"), lowest_geography = "not_applicable",
      disclosure_control = phs_disclosure_control("not_required")
    ),
    "'x'"
  )
})

test_that("a contract rejects a duplicated column name", {
  expect_error(
    phs_data_contract(
      "A",
      columns = list(x = phs_data_column("integer"), x = phs_data_column("string")),
      grain = "x", lowest_geography = "not_applicable",
      disclosure_control = phs_disclosure_control("not_required")
    ),
    "'x'"
  )
})

test_that("a contract rejects a columns entry that is not a phs_data_column() object", {
  expect_error(
    phs_data_contract("A", columns = list(x = "not a column"),
                      grain = "x", lowest_geography = "not_applicable",
                      disclosure_control = phs_disclosure_control("not_required")),
    "'x'"
  )
})

test_that("conforms_to must be a non-empty character vector when given", {
  expect_error(
    phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                      grain = "x", lowest_geography = "not_applicable",
                      disclosure_control = phs_disclosure_control("not_required"),
                      conforms_to = 123),
    "conforms_to"
  )
})

test_that("legal_basis must be a non-empty character vector when given", {
  expect_error(
    phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                      grain = "x", lowest_geography = "not_applicable",
                      disclosure_control = phs_disclosure_control("not_required"),
                      legal_basis = character(0)),
    "legal_basis"
  )
})

test_that("a contract rejects a version below its minimum", {
  expect_error(
    phs_data_contract("A", columns = list(x = phs_data_column("integer")),
                      grain = "x", lowest_geography = "not_applicable",
                      disclosure_control = phs_disclosure_control("not_required"),
                      version = 0),
    "version"
  )
})

test_that("metadata arguments must all be named", {
  expect_error(phs_data_metadata("blue"), "unnamed")
})

test_that("a column's null markers cannot include NA", {
  expect_error(phs_data_column("string", null = c("", NA)), "null")
})

test_that("a column name may not begin with an underscore", {
  expect_error(
    phs_data_contract(
      "A", columns = list(`_id` = phs_data_column("integer")),
      grain = "not_applicable", lowest_geography = "not_applicable",
      disclosure_control = phs_disclosure_control("not_required")
    ),
    "_id"
  )
})

test_that("a column name may not contain a space", {
  expect_error(
    phs_data_contract(
      "A", columns = list(`a b` = phs_data_column("integer")),
      grain = "not_applicable", lowest_geography = "not_applicable",
      disclosure_control = phs_disclosure_control("not_required")
    ),
    "a b"
  )
})

test_that("a column name of letters, digits and underscores is accepted", {
  ct <- phs_data_contract(
    "A", columns = list(hb_name_2 = phs_data_column("integer")),
    grain = "not_applicable", lowest_geography = "not_applicable",
    disclosure_control = phs_disclosure_control("not_required")
  )

  expect_equal(names(ct$columns), "hb_name_2")
})
