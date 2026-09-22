# The configuration reference is read from the yaml file's own comments,
# so the article and the file cannot disagree. These tests keep every
# key described.

test_that("config_reference() lists exactly the keys the yaml defines", {
  ref <- config_reference()
  expect_setequal(ref$key, flatten_config_keys(phs_config()))
})

test_that("every configuration key carries a description", {
  ref <- config_reference()
  undescribed <- ref$key[!nzchar(trimws(ref$description))]
  expect_length(undescribed, 0)
})

test_that("config_reference() reports defaults as written", {
  ref <- config_reference()
  expect_equal(ref$default[ref$key == "data.contract_level"], "report")
  expect_equal(ref$default[ref$key == "app.banner.enabled"], "false")
})

test_that("a quoted value containing a hash keeps the hash and its comment", {
  tmp <- withr::local_tempfile(fileext = ".yml")
  writeLines(c(
    "default:",
    "  site:",
    "    landing: \"https://example.org/page#section\" # Where the logo links to.",
    "    label: 'a # b' # Text with a hash inside quotes."
  ), tmp)
  ref <- config_reference(tmp)
  expect_equal(ref$default[ref$key == "site.landing"], "https://example.org/page#section")
  expect_equal(ref$description[ref$key == "site.landing"], "Where the logo links to.")
  expect_equal(ref$default[ref$key == "site.label"], "a # b")
  expect_equal(ref$description[ref$key == "site.label"], "Text with a hash inside quotes.")
})
