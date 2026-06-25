# test-internal_links.R
# Tests for phs_internal_link and navigation integration

# ==============================================================================
# phs_internal_link constructor
# ==============================================================================

test_that("phs_internal_link produces an anchor tag", {
  link <- phs_internal_link("Click me", "accessibility")
  expect_s3_class(link, "shiny.tag")
  expect_equal(link$name, "a")
})

test_that("phs_internal_link has data-phs-link-to attribute", {
  link <- phs_internal_link("Link text", "privacy")
  expect_equal(
    link$attribs[["data-phs-link-to"]],
    "privacy"
  )
})

test_that("phs_internal_link has onclick JS", {
  link <- phs_internal_link("Link text", "accessibility")
  expect_match(
    link$attribs$onclick,
    "phs-nav-goto"
  )
  expect_match(
    link$attribs$onclick,
    "accessibility"
  )
})

test_that("phs_internal_link has phs-internal-link class", {
  link <- phs_internal_link("Link text", "home")
  expect_match(link$attribs$class, "phs-internal-link")
})

test_that("phs_internal_link adds custom CSS classes", {
  link <- phs_internal_link("Link text", "data", class = "extra-class")
  expect_match(link$attribs$class, "phs-internal-link")
  expect_match(link$attribs$class, "extra-class")
})

test_that("phs_internal_link works with id-safe hierarchical IDs", {
  link <- phs_internal_link("See flu data", "vaccination-uptake__flu")
  expect_equal(
    link$attribs[["data-phs-link-to"]],
    "vaccination-uptake__flu"
  )
  expect_match(
    link$attribs$onclick,
    "vaccination-uptake__flu"
  )
})

test_that("phs_internal_link has href='#'", {
  link <- phs_internal_link("Link", "home")
  expect_equal(link$attribs$href, "#")
})

test_that("phs_internal_link validates inputs", {
  expect_error(
    phs_internal_link(123, "home"),
    "label"
  )
  expect_error(
    phs_internal_link("link", 123),
    "target_id"
  )
})


# ==============================================================================
# Table with metadata produces card footer with internal link
# ==============================================================================

test_that("table with metadata shows link when about_data page exists", {
  tbl <- phs_table(
    data.frame(x = 1),
    caption = "Test",
    metadata = list(source = "SMR01")
  )
  result <- materialise(tbl, context = list(
    page_index = 1L, section_index = 1L, item_index = 1L,
    has_about_data_page = TRUE
  ))
  ui_html <- as.character(result$ui)
  expect_match(ui_html, "phs-internal-link")
  expect_match(ui_html, "About this data")
  expect_match(ui_html, "data-phs-link-to=\"about-data\"")
})

test_that("table with metadata hides link when about_data page absent", {
  tbl <- phs_table(
    data.frame(x = 1),
    caption = "Test",
    metadata = list(source = "SMR01")
  )
  result <- materialise(tbl, context = list(
    page_index = 1L, section_index = 1L, item_index = 1L,
    has_about_data_page = FALSE
  ))
  ui_html <- as.character(result$ui)
  expect_no_match(ui_html, "About this data")
})

test_that("table with metadata defaults to no link without context flag", {
  tbl <- phs_table(
    data.frame(x = 1),
    caption = "Test",
    metadata = list(source = "SMR01")
  )
  result <- materialise(tbl, context = list(
    page_index = 1L, section_index = 1L, item_index = 1L
  ))
  ui_html <- as.character(result$ui)
  expect_no_match(ui_html, "About this data")
})

test_that("table without metadata has no card footer link", {
  tbl <- phs_table(data.frame(x = 1), caption = "Test")
  result <- materialise(tbl, context = list(
    page_index = 1L, section_index = 1L, item_index = 1L
  ))
  ui_html <- as.character(result$ui)
  expect_no_match(ui_html, "phs-internal-link")
})


# ==============================================================================
# Footer links have data-phs-link-to attributes
# ==============================================================================

test_that("footer accessibility link has data-phs-link-to", {
  footer <- phs_footer_internal(
    metadata = list(),
    config = phs_config(config = list(
      compliance = list(
        accessibility_statement = list(enabled = TRUE),
        privacy_notice = list(enabled = FALSE)
      )
    ))
  )
  footer_html <- as.character(footer)
  expect_match(footer_html, "data-phs-link-to=\"accessibility\"")
  expect_match(footer_html, "phs-nav-goto")
})

test_that("footer privacy link has data-phs-link-to", {
  footer <- phs_footer_internal(
    metadata = list(),
    config = phs_config(config = list(
      compliance = list(
        accessibility_statement = list(enabled = FALSE),
        privacy_notice = list(enabled = TRUE)
      )
    ))
  )
  footer_html <- as.character(footer)
  expect_match(footer_html, "data-phs-link-to=\"privacy\"")
  expect_match(footer_html, "phs-nav-goto")
})
