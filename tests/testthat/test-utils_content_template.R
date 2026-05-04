# Tests for load_compliance_template() — extracts the first H1 from a
# markdown template as the page title and strips it from the body so the
# per-page header H1 is not duplicated by a body H1.

write_tmp_md <- function(content) {
  path <- tempfile(fileext = ".md")
  writeLines(content, path)
  path
}

test_that("load_compliance_template extracts the first H1 and strips it", {
  path <- write_tmp_md(c(
    "# Accessibility Statement",
    "",
    "## Compliance status",
    "",
    "This application is partially compliant."
  ))
  parsed <- load_compliance_template(
    path,
    fallback_title = "fallback",
    fallback_body = "fallback body"
  )
  expect_equal(parsed$title, "Accessibility Statement")
  expect_match(parsed$body, "## Compliance status", fixed = TRUE)
  # The H1 line and the blank line directly after it are stripped.
  expect_no_match(parsed$body, "# Accessibility Statement", fixed = TRUE)
  expect_false(startsWith(parsed$body, "\n"))
})

test_that("load_compliance_template applies {{placeholder}} substitutions", {
  path <- write_tmp_md(c(
    "# About {{app_title}}",
    "",
    "This app is {{app_title}}, with email {{contact_email}}."
  ))
  parsed <- load_compliance_template(
    path,
    substitutions = list(
      app_title = "Hospital Activity",
      contact_email = "team@phs.scot"
    ),
    fallback_title = "fallback",
    fallback_body = "fallback body"
  )
  expect_equal(parsed$title, "About Hospital Activity")
  expect_match(parsed$body, "Hospital Activity", fixed = TRUE)
  expect_match(parsed$body, "team@phs.scot", fixed = TRUE)
})

test_that("load_compliance_template falls back when path is missing", {
  parsed <- load_compliance_template(
    path = "/no/such/file.md",
    fallback_title = "Default title",
    fallback_body = "Default body"
  )
  expect_equal(parsed$title, "Default title")
  expect_equal(parsed$body, "Default body")
})

test_that("load_compliance_template falls back when no top-level H1 is present", {
  path <- write_tmp_md(c(
    "## Just a sub-section",
    "",
    "No H1 here."
  ))
  parsed <- load_compliance_template(
    path,
    fallback_title = "Fallback heading",
    fallback_body = "ignored"
  )
  expect_equal(parsed$title, "Fallback heading")
  # Body is the whole template (it had no H1 to strip).
  expect_match(parsed$body, "Just a sub-section", fixed = TRUE)
})

test_that("load_compliance_template ignores H2+ when picking the title", {
  # A `##` line should not be treated as the H1 — only a single-hash heading.
  path <- write_tmp_md(c(
    "## Sub heading first",
    "",
    "# Real H1",
    "",
    "Body content."
  ))
  parsed <- load_compliance_template(
    path,
    fallback_title = "fallback",
    fallback_body = "fallback body"
  )
  expect_equal(parsed$title, "Real H1")
  # The H2 is preserved in the body; the H1 line was stripped.
  expect_match(parsed$body, "## Sub heading first", fixed = TRUE)
  expect_no_match(parsed$body, "# Real H1", fixed = TRUE)
})

test_that("compliance pages now use the markdown H1 as their title", {
  acc <- compliance_accessibility_page(
    metadata = list(title = "Test publication")
  )
  expect_s3_class(acc, "phs_page")
  # Title comes from the markdown template's `# Heading` line (sentence case).
  expect_equal(acc$title, "Accessibility statement")
})
