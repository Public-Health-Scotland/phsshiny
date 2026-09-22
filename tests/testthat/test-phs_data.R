# A declaration names a dataset once. The framework reads the object's
# id, origin and contract. Nothing here reads rows until asked.

frame <- data.frame(hb = c("A", "B"), n = c(1, 2))

# The process store outlives a single test file, so clear it on the way
# out and leave the next file with an empty one.
withr::defer(reset_process_data_store())

test_that("phs_data() derives its id from the name and records the origin kind", {
  d <- phs_data("Hospital admissions", frame)
  expect_s3_class(d, "phs_data")
  expect_equal(d$id, "hospital_admissions")
  expect_equal(d$origin, "frame")
  expect_equal(d$role, "release")
  expect_null(d$contract)
})

test_that("phs_data() accepts an explicit id and validates it", {
  expect_equal(phs_data("Admissions", frame, id = "adm")$id, "adm")
  expect_error(phs_data("!!!", frame), "id")
})

test_that("phs_data() refuses a reactive and names the working alternative", {
  r <- shiny::reactive(frame)
  expect_error(phs_data("Live", r), "zero-argument function")
})

test_that("phs_data() classifies a file origin by extension and normalises the path", {
  tmp <- withr::local_tempfile(fileext = ".rds")
  saveRDS(frame, tmp)
  d <- phs_data("From file", tmp)
  expect_equal(d$origin, "file")
  expect_equal(d$path, normalizePath(tmp, winslash = "/"))
  expect_error(phs_data("Odd", "data.xlsx"), "rds")
})

test_that("phs_data() accepts a zero-argument function and rejects one with arguments", {
  expect_equal(phs_data("Lazy", function() frame)$origin, "function")
  expect_error(phs_data("Lazy", function(x) frame), "zero-argument")
})

test_that("phs_data() accepts a pin source", {
  d <- phs_data("Pinned", phs_pin_source("board", "adm", version = "v1"))
  expect_equal(d$origin, "pin")
  expect_s3_class(d$source, "phs_pin_source")
})

test_that("phs_data() validates role and metadata", {
  expect_error(phs_data("X", frame, role = "other"), "role")
  expect_error(phs_data("X", frame, metadata = list(bogus = 1)), "phs_data_metadata")
  m <- phs_data_metadata(title = "T")
  expect_identical(phs_data("X", frame, metadata = m)$metadata, m)
})

test_that("a contract may be an object, a path, or found beside a file origin", {
  contract <- phs_data_contract(
    name = "adm",
    columns = list(hb = phs_data_column("string"), n = phs_data_column("integer")),
    grain = "hb", lowest_geography = "S08",
    disclosure_control = phs_disclosure_control("not_required")
  )
  expect_identical(phs_data("X", frame, contract = contract)$contract, contract)

  dir <- withr::local_tempdir()
  data_path <- file.path(dir, "adm.rds")
  saveRDS(frame, data_path)
  contract_path <- file.path(dir, "adm.contract.yml")
  write_data_contract(contract, contract_path)
  # A contract found beside the data is reported in the same form as the
  # data's own path, fully resolved and written with forward slashes on
  # every platform.
  expect_equal(
    phs_data("X", data_path)$contract,
    normalizePath(contract_path, winslash = "/")
  )
  expect_equal(phs_data("X", data_path, contract = contract_path)$contract, contract_path)

  bare <- file.path(dir, "other.rds")
  saveRDS(frame, bare)
  expect_null(phs_data("X", bare)$contract)
  expect_error(phs_data("X", frame, contract = "missing.yml"), "missing.yml")
})

test_that("read_declared_data() reads each origin kind and caches file reads", {
  expect_identical(read_declared_data(phs_data("A", frame)), frame)
  calls <- 0L
  lazy <- phs_data("B", function() {
    calls <<- calls + 1L
    frame
  })
  read_declared_data(lazy)
  read_declared_data(lazy)
  expect_equal(calls, 1L)

  tmp <- withr::local_tempfile(fileext = ".csv")
  utils::write.csv(frame, tmp, row.names = FALSE)
  d <- phs_data("C", tmp)
  first <- read_declared_data(d)
  expect_equal(names(first), c("hb", "n"))
  key <- origin_cache_key(d)
  expect_true(process_data_store()$exists(key))
})

test_that("a file changed on disk is read again", {
  tmp <- withr::local_tempfile(fileext = ".rds")
  saveRDS(frame, tmp)
  d <- phs_data("D", tmp)
  expect_equal(nrow(read_declared_data(d)), 2L)
  Sys.sleep(1.1)
  saveRDS(rbind(frame, frame), tmp)
  expect_equal(nrow(read_declared_data(d)), 4L)
})

test_that("a parquet path is a file origin", {
  tmp <- withr::local_tempfile(fileext = ".parquet")
  writeLines("placeholder", tmp)
  expect_equal(phs_data("Parquet", tmp)$origin, "file")
})

test_that("reading a parquet file without nanoparquet names the missing package", {
  skip_if(
    requireNamespace("nanoparquet", quietly = TRUE),
    "nanoparquet is installed, so the missing-package branch cannot be reached"
  )
  tmp <- withr::local_tempfile(fileext = ".parquet")
  writeLines("placeholder", tmp)
  expect_error(read_declared_data(phs_data("Parquet read", tmp)), "nanoparquet")
})

test_that("check_origin_exists() names the declaration, path and kind on one line", {
  d <- phs_data("Gone", "/no/such/file.rds")
  expect_error(check_origin_exists(d), "Gone.*file\\.rds.*file")
  expect_invisible(check_origin_exists(phs_data("Here", frame)))
})

test_that("a pin origin needs the pins package and a board", {
  expect_error(phs_pin_source("", "adm"), "board")
  expect_error(phs_pin_source("board", ""), "name")
})

test_that("phs_pin_source() refuses anything that is neither a path nor a board", {
  expect_error(phs_pin_source(NULL, "adm"), "board")
  expect_error(phs_pin_source(list(), "adm"), "board")
})

test_that("a frame larger than the store allows is reported rather than silently re-read", {
  informed <- FALSE
  store <- cachem::cache_mem(max_size = 1024)
  testthat::local_mocked_bindings(
    dev_inform = function(...) informed <<- TRUE,
    process_data_store = function() store
  )
  big <- data.frame(x = seq_len(5000))
  d <- phs_data("Big", function() big)
  expect_identical(read_declared_data(d), big)
  expect_false(store$exists(origin_cache_key(d)))
  expect_true(informed)
  # The second read still produces the data, from the origin again.
  expect_identical(read_declared_data(d), big)
})

test_that("the contract-path error names the dataset it was declared for", {
  expect_error(
    phs_data("Admissions", frame, contract = "missing.yml"),
    "Admissions.*missing\\.yml"
  )
})
