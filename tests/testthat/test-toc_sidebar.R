# Tests for the page-level TOC sidebar.
#
# Pure helpers are tested directly (ensure_unique_ids, build_toc_from_page
# return-value shape); the materialise integration is exercised via a
# real `phs_page(toc = TRUE)` -> materialise() round-trip and HTML
# assertions on the resulting markup.

build_toc_from_page <- phsshiny:::build_toc_from_page
ensure_unique_ids <- phsshiny:::ensure_unique_ids


# ==============================================================================
# ensure_unique_ids
# ==============================================================================

test_that("ensure_unique_ids passes through already-unique input", {
  expect_equal(ensure_unique_ids(c("a", "b", "c")), c("a", "b", "c"))
})

test_that("ensure_unique_ids appends -2, -3 on collisions", {
  expect_equal(
    ensure_unique_ids(c("trends", "trends", "trends", "other")),
    c("trends", "trends-2", "trends-3", "other")
  )
})

test_that("ensure_unique_ids coerces empty strings to 'section'", {
  expect_equal(
    ensure_unique_ids(c("", "", "named")),
    c("section", "section-2", "named")
  )
})

test_that("ensure_unique_ids: collisions ignore order of non-colliding entries", {
  # The function is left-to-right deterministic: first occurrence wins
  # the bare slug, later occurrences get suffixes.
  expect_equal(
    ensure_unique_ids(c("a", "b", "a", "b", "a")),
    c("a", "b", "a-2", "b-2", "a-3")
  )
})


# ==============================================================================
# build_toc_from_page
# ==============================================================================

test_that("build_toc_from_page returns NULL aside when page has no titled sections", {
  page <- phs_page(
    "Empty",
    phs_section(phs_text("No title here")) # layout-only headerless section
  )
  bundle <- build_toc_from_page(page)
  expect_null(bundle$aside)
  expect_length(bundle$section_ids, 0L)
})

test_that("build_toc_from_page collects titled top-level sections", {
  page <- phs_page(
    "With TOC",
    phs_section("Overview", phs_text("...")),
    phs_section(phs_text("Untitled — skipped")),
    phs_section("Year trends", phs_text("..."))
  )
  bundle <- build_toc_from_page(page)
  expect_false(is.null(bundle$aside))
  # Position keys match the child index of each titled section
  # ("1" -> overview, "3" -> year-trends; "2" is the untitled section
  # which is skipped).
  expect_setequal(names(bundle$section_ids), c("1", "3"))
  expect_equal(bundle$section_ids[["1"]], "overview")
  expect_equal(bundle$section_ids[["3"]], "year-trends")
})

test_that("build_toc_from_page de-duplicates colliding slug IDs", {
  page <- phs_page(
    "Dup",
    phs_section("Trends", phs_text("...")),
    phs_section("Trends", phs_text("..."))
  )
  bundle <- build_toc_from_page(page)
  expect_equal(unname(bundle$section_ids), c("trends", "trends-2"))
})

test_that("build_toc_from_page aside contains anchor links with the resolved IDs", {
  page <- phs_page(
    "Anchor test",
    phs_section("Year trends", phs_text("...")),
    phs_section("By board", phs_text("..."))
  )
  bundle <- build_toc_from_page(page)
  html <- as.character(bundle$aside)
  expect_match(html, 'href="#year-trends"', fixed = TRUE)
  expect_match(html, 'href="#by-board"', fixed = TRUE)
  expect_match(html, 'data-target-id="year-trends"', fixed = TRUE)
  expect_match(html, 'data-target-id="by-board"', fixed = TRUE)
})

test_that("build_toc_from_page aside uses the ARIA disclosure pattern", {
  page <- phs_page(
    "Aria",
    phs_section("Year trends", phs_text("..."))
  )
  html <- as.character(build_toc_from_page(page)$aside)
  expect_match(html, "<aside class=\"phs-toc\"", fixed = TRUE)
  # No <details> - the implementation uses <button aria-expanded> +
  # <nav [hidden]> so visibility can be reset on resize.
  expect_no_match(html, "<details", fixed = TRUE)
  # ARIA disclosure: button with aria-expanded + aria-controls
  # pointing at the nav's id.
  expect_match(html, "phs-toc__toggle", fixed = TRUE)
  # Accordion defaults to CLOSED at narrow widths. Wide viewports
  # use CSS to force-show the nav regardless of [hidden] / aria-expanded.
  expect_match(html, "aria-expanded=\"false\"", fixed = TRUE)
  expect_match(html, "aria-controls=\"phs-toc-nav-", fixed = TRUE)
  # The toggle text is the same heading - rendered visibly at narrow
  # widths, accessible at all widths.
  expect_match(html, "On this page", fixed = TRUE)
  # <nav> is aria-labelledby-linked to the heading inside it so
  # screen-readers announce the landmark with its label.
  expect_match(html, "aria-labelledby=\"phs-toc-heading-", fixed = TRUE)
  # The nav element's id matches what aria-controls points at.
  expect_match(html, "id=\"phs-toc-nav-", fixed = TRUE)
  # [hidden] on the nav: narrow viewports start with the accordion
  # collapsed; wide viewports override via CSS.
  expect_match(html, "<nav", fixed = TRUE)
  expect_match(html, " hidden", fixed = TRUE)
})


# ==============================================================================
# materialise.phs_page integration (toc = TRUE)
# ==============================================================================

test_that("materialise.phs_page with toc = FALSE renders no TOC sidebar", {
  page <- phs_page("No TOC",
    phs_section("Year trends", phs_text("...")),
    toc = FALSE
  )
  result <- materialise(page, ns = shiny::NS(NULL), context = list(page_index = 1L))
  html <- as.character(result$ui)
  expect_no_match(html, "phs-toc", fixed = TRUE)
  expect_no_match(html, "phs-page-grid--toc", fixed = TRUE)
})

test_that("materialise.phs_page with toc = TRUE wraps main in the grid + sidebar", {
  page <- phs_page("With TOC",
    phs_section("Overview", phs_text("...")),
    phs_section("Year trends", phs_text("...")),
    toc = TRUE
  )
  result <- materialise(page, ns = shiny::NS(NULL), context = list(page_index = 1L))
  html <- as.character(result$ui)

  # Grid wrapper present
  expect_match(html, "phs-page-grid--toc", fixed = TRUE)
  # TOC sidebar present
  expect_match(html, "<aside class=\"phs-toc\"", fixed = TRUE)
  expect_match(html, "phs-toc__link", fixed = TRUE)
  # Links resolve to anchor IDs
  expect_match(html, 'href="#overview"', fixed = TRUE)
  expect_match(html, 'href="#year-trends"', fixed = TRUE)
  # The section elements themselves carry matching IDs - that's what
  # makes the anchors resolve.
  expect_match(html, 'id="overview"', fixed = TRUE)
  expect_match(html, 'id="year-trends"', fixed = TRUE)
  # The page header is lifted OUT of <main> so it can span both grid
  # columns at wide widths. Source order: header -> aside -> main.
  # The aside position is anchored on its opening tag, not a bare
  # "phs-toc" substring search, because the grid wrapper's own
  # data-phs-toc-wide attribute also contains that substring and sits
  # earlier in the markup.
  header_pos <- regexpr("phs-page-header", html, fixed = TRUE)
  aside_pos <- regexpr("<aside class=\"phs-toc\"", html, fixed = TRUE)
  main_pos <- regexpr("phs-main-content", html, fixed = TRUE)
  expect_true(header_pos < aside_pos)
  expect_true(aside_pos < main_pos)
})

test_that("materialise.phs_page with toc = TRUE but no titled sections skips the TOC", {
  page <- phs_page("Empty TOC",
    phs_section(phs_text("Layout only")), # no title
    toc = TRUE
  )
  result <- materialise(page, ns = shiny::NS(NULL), context = list(page_index = 1L))
  html <- as.character(result$ui)
  # No TOC chrome when there's nothing to list.
  expect_no_match(html, "phs-toc", fixed = TRUE)
  expect_no_match(html, "phs-page-grid--toc", fixed = TRUE)
})


# ==============================================================================
# phs_page validation
# ==============================================================================

test_that("phs_page(toc = ...) rejects non-logical input", {
  expect_error(
    phs_page("X", toc = "yes"),
    "toc"
  )
  expect_error(
    phs_page("X", toc = c(TRUE, FALSE)),
    "toc"
  )
})

test_that("phs_page(toc = ...) defaults to FALSE", {
  expect_false(phs_page("X")$toc)
  expect_false(phs_page("X", toc = FALSE)$toc)
  expect_true(phs_page("X", toc = TRUE)$toc)
})
