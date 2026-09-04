# test-phs_text_file.R
# Protects the file form of a text block. Reading a Markdown file is a
# separate constructor from inline prose, so a string given to phs_text()
# is never mistaken for a file name and the intent is visible at the call
# site.

# ==============================================================================
# Constructor
# ==============================================================================

test_that("phs_text_file creates the right class chain", {
  txt <- phs_text_file("methodology.md")
  expect_s3_class(txt, "phs_text_file")
  expect_s3_class(txt, "phs_text")
  expect_s3_class(txt, "phs_content")
})

test_that("phs_text_file stores the path", {
  txt <- phs_text_file("docs/methodology.md")
  expect_equal(txt$path, "docs/methodology.md")
})

test_that("phs_text_file rejects a non-string path", {
  expect_error(phs_text_file(123), "path")
  expect_error(phs_text_file(NULL), "path")
  expect_error(phs_text_file(c("a.md", "b.md")), "path")
})

test_that("phs_text_file is accepted as page and section content", {
  page <- phs_page("Methods", phs_section("Detail", phs_text_file("m.md")))
  expect_s3_class(page$children[[1]]$children[[1]], "phs_text_file")
})

# ==============================================================================
# phs_text never sniffs for a file
# ==============================================================================

test_that("phs_text treats a string ending in .md as prose", {
  txt <- phs_text("methodology.md")
  expect_equal(txt$content, "methodology.md")
  expect_false(inherits(txt, "phs_text_file"))
  html <- htmltools::renderTags(materialise(txt)$ui)$html
  expect_match(html, "<p>methodology.md</p>", fixed = TRUE)
})

# ==============================================================================
# Rendering
# ==============================================================================

test_that("materialise.phs_text_file renders the file's markdown", {
  tmp <- tempfile(fileext = ".md")
  writeLines("# Hello\n\nWorld with **bold**", tmp)
  on.exit(unlink(tmp))

  result <- materialise(phs_text_file(tmp))
  expect_null(result$server)
  html <- htmltools::renderTags(result$ui)$html
  expect_match(html, "phs-text-block", fixed = TRUE)
  expect_match(html, "<h1[^>]*>Hello</h1>")
  expect_match(html, "<strong>bold</strong>", fixed = TRUE)
})

test_that("materialise.phs_text_file warns and shows a note for a missing file", {
  txt <- phs_text_file("nonexistent_file.md")
  expect_warning(
    result <- materialise(txt),
    "not found"
  )
  html <- htmltools::renderTags(result$ui)$html
  expect_match(html, "File not found", fixed = TRUE)
  expect_match(html, "nonexistent_file.md", fixed = TRUE)
})
