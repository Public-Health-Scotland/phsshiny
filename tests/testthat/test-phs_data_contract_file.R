# A contract travels with its data as a file, so the pipeline that builds a
# dataset and the application that reads it work from one description rather
# than two that can drift apart.

make_contract <- function() {
  phs_data_contract(
    name    = "Admissions",
    columns = list(year = phs_data_column("gYear"),
                   hb   = phs_data_column("string", null = c("", "Unknown"))),
    grain              = "year",
    lowest_geography   = "S08",
    disclosure_control = phs_disclosure_control("applied", method = "rounding to 5"),
    metadata           = phs_data_metadata(
      identifier = "phs-admissions",
      sources    = list(phs_data_source("SMR01", scheme = "phs.ndc",
                                        contribution = "subject"))
    )
  )
}

test_that("a contract survives being written and read back", {
  dir  <- withr::local_tempdir()
  ct   <- make_contract()
  path <- file.path(dir, "admissions.contract.yml")

  write_data_contract(ct, path)
  back <- read_data_contract(path)

  expect_equal(back$name, ct$name)
  expect_equal(names(back$columns), names(ct$columns))
  expect_equal(back$columns$hb$null, c("", "Unknown"))
  expect_equal(back$grain, ct$grain)
  expect_equal(back$lowest_geography, "S08")
  expect_equal(back$disclosure_control$status, "applied")
  expect_equal(back$metadata$sources[[1]]$scheme, "phs.ndc")
})

test_that("what is read back is a contract, not a plain list", {
  dir  <- withr::local_tempdir()
  path <- file.path(dir, "a.contract.yml")
  write_data_contract(make_contract(), path)

  back <- read_data_contract(path)

  expect_s3_class(back, "phs_data_contract")
  expect_s3_class(back$columns$year, "phs_data_column")
  expect_s3_class(back$disclosure_control, "phs_disclosure_control")
  expect_s3_class(back$metadata$sources[[1]], "phs_data_source")
})

test_that("writing the same contract twice gives an identical file", {
  dir <- withr::local_tempdir()
  ct  <- make_contract()
  a   <- file.path(dir, "a.contract.yml")
  b   <- file.path(dir, "b.contract.yml")

  write_data_contract(ct, a)
  write_data_contract(ct, b)

  expect_equal(readLines(a), readLines(b))
})

test_that("column order survives the round trip", {
  dir <- withr::local_tempdir()
  ct <- phs_data_contract(
    "A",
    columns = list(
      b = phs_data_column("integer"),
      a = phs_data_column("string"),
      c = phs_data_column("number")
    ),
    grain = "a", lowest_geography = "not_applicable",
    disclosure_control = phs_disclosure_control("not_required")
  )

  path <- file.path(dir, "order.contract.yml")
  write_data_contract(ct, path)

  expect_equal(names(read_data_contract(path)$columns), c("b", "a", "c"))
})

test_that("reading a file that is not a contract is reported clearly", {
  dir  <- withr::local_tempdir()
  # Named without "contract" in the path, and matched on the exact
  # wording below, so this cannot pass merely because the file's own
  # naming convention echoes the word "contract" back at it.
  path <- file.path(dir, "hello.yml")
  writeLines("hello: world", path)

  expect_error(
    read_data_contract(path),
    "does not look like a contract file",
    fixed = TRUE
  )
})

test_that("reading a contract written by a later version is reported clearly", {
  dir  <- withr::local_tempdir()
  path <- file.path(dir, "future.contract.yml")
  writeLines(c("contract_version: 99", "name: A"), path)

  expect_error(read_data_contract(path), "99")
})

test_that("a non-numeric contract_version is reported clearly, not as 'newer'", {
  dir  <- withr::local_tempdir()
  path <- file.path(dir, "bad-version.contract.yml")
  writeLines(c("contract_version: abc", "name: A"), path)

  err <- tryCatch(read_data_contract(path), error = function(e) e)

  expect_s3_class(err, "error")
  expect_match(conditionMessage(err), path, fixed = TRUE)
  expect_no_match(conditionMessage(err), "newer")
})

test_that("a constructor error while rebuilding a contract names the file and keeps the reason", {
  dir  <- withr::local_tempdir()
  path <- file.path(dir, "bad-column.contract.yml")
  writeLines(c(
    "contract_version: 1",
    "name: A",
    "columns:",
    "  x:",
    "    type: not_a_real_type",
    "grain: x",
    "lowest_geography: not_applicable",
    "disclosure_control:",
    "  status: not_required",
    "version: 1"
  ), path)

  err <- tryCatch(read_data_contract(path), error = function(e) e)

  expect_s3_class(err, "error")
  expect_match(conditionMessage(err), path, fixed = TRUE)
  expect_match(conditionMessage(err), "not_a_real_type", fixed = TRUE)
})

test_that("malformed yaml is reported with the path and the parser's own reason spliced in", {
  # read_data_contract() deliberately keeps the underlying yaml parser's
  # own message rather than replacing it, since that is the half that
  # actually says what is wrong with the file's syntax. "could not be
  # read as yaml" is the wording only this wrapping step produces. A raw
  # parser error reaches the caller under a different message entirely,
  # with no mention of the file's path.
  dir  <- withr::local_tempdir()
  path <- file.path(dir, "broken.contract.yml")
  writeLines(c("contract_version: 1", "columns: [oops"), path)

  err <- tryCatch(read_data_contract(path), error = function(e) e)

  expect_s3_class(err, "error")
  expect_match(conditionMessage(err), "could not be read as yaml", fixed = TRUE)
  expect_match(conditionMessage(err), path, fixed = TRUE)
})

test_that("reading a file that does not exist names the path", {
  expect_error(read_data_contract("no/such/file.contract.yml"), "no/such/file")
})

test_that("a contract is found beside the data file it describes", {
  dir <- withr::local_tempdir()
  writeLines("year\n2024", file.path(dir, "admissions.csv"))
  write_data_contract(make_contract(),
                      file.path(dir, "admissions.contract.yml"))

  found <- phsshiny:::contract_path_for(file.path(dir, "admissions.csv"))

  expect_true(file.exists(found))
})

test_that("no contract beside the data file gives nothing rather than an error", {
  dir <- withr::local_tempdir()
  writeLines("year\n2024", file.path(dir, "lonely.csv"))

  expect_null(phsshiny:::contract_path_for(file.path(dir, "lonely.csv")))
})

test_that("a source that is not a file path has no contract beside it", {
  expect_null(phsshiny:::contract_path_for(data.frame(x = 1)))
})

# strip_extension() only looks at a path's final segment (the file's own
# name), never at its directory, so a directory whose own name contains
# a dot is carried through untouched. A personal Google Drive folder
# commonly has a dot in its name, as this very repository's working
# directory does, and an extensionless data source under one should
# still be looked up correctly.

test_that("an ordinary path with an extension has it dropped", {
  expect_equal(
    phsshiny:::strip_extension("/data/admissions.csv"),
    "/data/admissions"
  )
})

test_that("an extensionless path under a dotted directory is left untouched", {
  expect_equal(
    phsshiny:::strip_extension("/My Drive (a.b@example.com)/data/admissions"),
    "/My Drive (a.b@example.com)/data/admissions"
  )
})

test_that("a dotted directory with an extension present only loses the extension", {
  expect_equal(
    phsshiny:::strip_extension("/My Drive (a.b@example.com)/data/admissions.csv"),
    "/My Drive (a.b@example.com)/data/admissions"
  )
})

test_that("a bare filename with no directory has its extension dropped", {
  expect_equal(phsshiny:::strip_extension("admissions.csv"), "admissions")
})

test_that("a filename beginning with a dot is left untouched, not emptied", {
  # The dot in ".gitignore" sits at the very start, with nothing before
  # it to call a "name" once the extension is removed, so it is not
  # read as an extension separator at all.
  expect_equal(phsshiny:::strip_extension(".gitignore"), ".gitignore")
})
