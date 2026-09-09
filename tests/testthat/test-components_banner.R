# test-components_banner.R
# Tests for the application banner component


# ==============================================================================
# phs_banner
# ==============================================================================

test_that("banner dismiss button carries no inline script", {
  html <- as.character(phs_banner(type = "test", dismissible = TRUE))
  expect_match(html, "phs-banner-dismiss")
  expect_no_match(html, "onclick")
})
