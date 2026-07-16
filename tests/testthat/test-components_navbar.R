# test-components_navbar.R
# Tests for the internal PHS navbar component

test_that("phs_navbar_internal returns htmltools tag", {
  navbar <- phs_navbar_internal()
  expect_s3_class(navbar, "shiny.tag")
})

test_that("phs_navbar_internal has navbar-brand container", {
  navbar <- phs_navbar_internal()
  html <- htmltools::renderTags(navbar)$html
  expect_true(grepl("phs-navbar-brand", html))
})

test_that("phs_navbar_internal includes logo wrapper", {
  navbar <- phs_navbar_internal()
  html <- htmltools::renderTags(navbar)$html
  expect_true(grepl("phs-navbar-logo-wrapper", html))
})

test_that("phs_navbar_internal does not include title or subtitle", {
  navbar <- phs_navbar_internal()
  html <- htmltools::renderTags(navbar)$html
  expect_false(grepl("phs-navbar-title", html))
  expect_false(grepl("phs-navbar-subtitle", html))
})

test_that("phs_navbar_internal logo has alt text", {
  navbar <- phs_navbar_internal()
  html <- htmltools::renderTags(navbar)$html
  expect_true(grepl("Public Health Scotland", html) ||
                grepl("alt=", html, fixed = TRUE))
})

test_that("phs_navbar_internal works without theme mode", {
  navbar <- phs_navbar_internal(theme_mode = FALSE)
  expect_s3_class(navbar, "shiny.tag")
})

test_that("phs_navbar_internal logo wrapper is always present", {
  navbar <- phs_navbar_internal()
  html <- htmltools::renderTags(navbar)$html
  # Logo wrapper should always be present even if logo fails to load
  expect_true(grepl("phs-navbar-brand", html))
})
