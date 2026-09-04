# test-phs_text_links.R
# Protects the supported way to link between pages from text. A text block
# accepts markdown strings and phs_internal_link() results as pieces, joins
# them exactly as given, and the rendered block still carries the attribute
# the router uses to switch pages. This is the boundary between the link
# function, the text descriptor and the markdown renderer, so it is tested
# end to end rather than piece by piece.

# ==============================================================================
# phs_internal_link is recognisable as a link
# ==============================================================================

test_that("phs_internal_link carries a marker class as well as being a tag", {
  link <- phs_internal_link("See the data", "about-data")
  expect_s3_class(link, "phs_internal_link")
  expect_s3_class(link, "shiny.tag")
})

test_that("phs_internal_link still renders as a plain anchor inside other UI", {
  link <- phs_internal_link("See the data", "about-data")
  html <- as.character(htmltools::tags$li(link))
  expect_match(html, "<li>", fixed = TRUE)
  expect_match(html, 'data-phs-link-to="about-data"', fixed = TRUE)
})

# ==============================================================================
# phs_text accepts pieces
# ==============================================================================

test_that("phs_text joins several strings without adding separators", {
  txt <- phs_text("One ", "two", " three.")
  expect_equal(txt$content, "One two three.")
})

test_that("phs_text accepts a phs_internal_link between strings", {
  txt <- phs_text(
    "See ",
    phs_internal_link("the data page", "about-data"),
    " for more."
  )
  expect_s3_class(txt, "phs_text")
  expect_match(txt$content, "^See <a ", fixed = FALSE)
  expect_match(txt$content, 'data-phs-link-to="about-data"', fixed = TRUE)
  expect_match(txt$content, ">the data page</a> for more.$", fixed = FALSE)
})

test_that("phs_text accepts a phs_internal_link on its own", {
  txt <- phs_text(phs_internal_link("Back to summary", "summary"))
  expect_match(txt$content, 'data-phs-link-to="summary"', fixed = TRUE)
})

test_that("phs_text escapes the link label like any other tag text", {
  txt <- phs_text(phs_internal_link("A <b>bold</b> claim", "summary"))
  expect_match(txt$content, "&lt;b&gt;bold&lt;/b&gt;", fixed = TRUE)
})

test_that("phs_text rejects tags that are not phs_internal_link", {
  expect_error(
    phs_text("See ", htmltools::tags$a(href = "#", "raw")),
    "phs_internal_link"
  )
  expect_error(
    phs_text(htmltools::tags$p("raw")),
    "shiny.tag"
  )
})

test_that("phs_text rejects non-text pieces with the piece number", {
  expect_error(phs_text("ok", 42), "Piece 2")
  expect_error(phs_text("ok", NULL), "Piece 2")
  expect_error(phs_text(), "at least one")
})

test_that("phs_text rejects a missing or multi-element string", {
  expect_error(phs_text(NA_character_), "single, non-missing")
  expect_error(phs_text(c("a", "b")), "single, non-missing")
})

# ==============================================================================
# The rendered block still works with the router
# ==============================================================================

test_that("materialise.phs_text keeps the link attribute the router reads", {
  txt <- phs_text(
    "See ",
    phs_internal_link("the data page", "about-data"),
    " for more."
  )
  html <- htmltools::renderTags(materialise(txt)$ui)$html
  expect_match(html, 'data-phs-link-to="about-data"', fixed = TRUE)
  expect_match(html, 'class="phs-internal-link"', fixed = TRUE)
  expect_match(html, "<p>See <a ", fixed = TRUE)
  expect_match(html, "</a> for more.</p>", fixed = TRUE)
})

test_that("materialise.phs_text still renders markdown around the link", {
  txt <- phs_text(
    "**Bold** then ",
    phs_internal_link("a link", "summary"),
    "\n\n- item one\n- item two"
  )
  html <- htmltools::renderTags(materialise(txt)$ui)$html
  expect_match(html, "<strong>Bold</strong>", fixed = TRUE)
  expect_match(html, 'data-phs-link-to="summary"', fixed = TRUE)
  expect_match(html, "<li>item one</li>", fixed = TRUE)
})

# ==============================================================================
# Containers explain what to do with raw UI
# ==============================================================================

test_that("phs_page points raw UI at phs_text and phs_custom", {
  link <- phs_internal_link("See the data", "about-data")
  expect_error(
    phs_page("Information", phs_text("Intro"), link),
    "Item 2 in page 'Information' is raw Shiny UI"
  )
  expect_error(phs_page("Information", link), "phs_text()", fixed = TRUE)
  expect_error(phs_page("Information", link), "phs_custom()", fixed = TRUE)
})

test_that("phs_section points raw UI at phs_text and phs_custom", {
  expect_error(
    phs_section("Intro", htmltools::tags$p("raw")),
    "is raw Shiny UI"
  )
  expect_error(
    phs_section("Intro", htmltools::tagList(htmltools::tags$p("raw"))),
    "phs_custom()",
    fixed = TRUE
  )
})

test_that("phs_dashboard points raw UI at phs_text and phs_custom", {
  expect_error(
    phs_dashboard("Overview", htmltools::tags$p("raw")),
    "Item 1 in dashboard 'Overview' is raw Shiny UI"
  )
})

test_that("containers point a bare string at phs_text", {
  expect_error(
    phs_page("Information", "just a string"),
    "is a character string, not a content descriptor"
  )
  expect_error(
    phs_page("Information", "just a string"),
    "phs_text()",
    fixed = TRUE
  )
})

test_that("containers keep the descriptor message for other wrong types", {
  expect_error(
    phs_page("Information", 42),
    "must be a content descriptor"
  )
  expect_error(
    phs_page("Information", 42),
    "not 'numeric'"
  )
})
