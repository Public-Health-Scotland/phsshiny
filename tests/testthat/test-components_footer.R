# test-components_footer.R
# Tests for the internal PHS footer component

test_that("phs_footer_internal returns footer tag", {
  footer <- phs_footer_internal()
  expect_s3_class(footer, "shiny.tag")
  expect_equal(footer$name, "footer")
})

test_that("phs_footer_internal has correct CSS class", {
  footer <- phs_footer_internal()
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("phs-footer", html))
})

test_that("phs_footer_internal has contentinfo role", {
  footer <- phs_footer_internal()
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("contentinfo", html))
})

test_that("phs_footer_internal includes copyright", {
  footer <- phs_footer_internal()
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("Public Health Scotland", html))
  expect_true(grepl(format(Sys.Date(), "%Y"), html))
})

test_that("phs_footer_internal has 3-row layout structure", {
  footer <- phs_footer_internal()
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("phs-footer-row1", html))
  expect_true(grepl("phs-footer-row2", html))
  expect_true(grepl("phs-footer-row3", html))
})

test_that("phs_footer_internal displays app title and version", {
  footer <- phs_footer_internal(
    metadata = list(
      title = "COVID-19 Dashboard",
      version = "1.0.0"
    )
  )
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("COVID-19 Dashboard", html))
  expect_true(grepl("1.0.0", html))
  expect_true(grepl("phs-footer-app-title", html))
  expect_true(grepl("phs-footer-version-badge", html))
})

test_that("phs_footer_internal hides version when show_app_version is FALSE", {
  config <- phs_config(config = list(
    footer = list(show_app_version = FALSE)
  ))
  footer <- phs_footer_internal(
    metadata = list(title = "Test App", version = "1.0.0"),
    config = config
  )
  html <- htmltools::renderTags(footer)$html
  expect_false(grepl("phs-footer-version-badge", html))
})

test_that("phs_footer_internal shows compliance links from config", {
  config <- phs_config(config = list(
    compliance = list(
      accessibility_statement = list(enabled = TRUE),
      privacy_notice = list(enabled = TRUE),
      cookies = list(enabled = TRUE),
      terms_and_conditions = list(enabled = TRUE),
      contact = list(enabled = TRUE)
    )
  ))
  footer <- phs_footer_internal(config = config)
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("Accessibility", html))
  expect_true(grepl("Privacy", html))
  expect_true(grepl("Cookies", html))
  expect_true(grepl("Terms and Conditions", html))
  expect_true(grepl("Contact", html))
})

test_that("phs_footer_internal hides disabled compliance links", {
  config <- phs_config(config = list(
    compliance = list(
      accessibility_statement = list(enabled = FALSE),
      privacy_notice = list(enabled = FALSE),
      cookies = list(enabled = FALSE),
      terms_and_conditions = list(enabled = FALSE),
      contact = list(enabled = FALSE)
    )
  ))
  footer <- phs_footer_internal(config = config)
  html <- htmltools::renderTags(footer)$html
  expect_false(grepl("Accessibility", html))
  expect_false(grepl("Privacy", html))
  expect_false(grepl("Cookies", html))
  expect_false(grepl("Terms and Conditions", html))
  expect_false(grepl("Contact", html))
})

test_that("phs_footer_internal includes publichealthscotland.scot link", {
  footer <- phs_footer_internal()
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("publichealthscotland.scot", html))
  expect_true(grepl("phs-footer-phs-link", html))
})

test_that("phs_footer_internal includes social media icons", {
  config <- phs_config(config = list(
    footer = list(
      social_media = list(
        enabled = TRUE,
        links = list(
          linkedin = "https://www.linkedin.com/company/public-health-scotland",
          facebook = "https://www.facebook.com/publichealthscotland",
          instagram = "https://www.instagram.com/publichealthscotland",
          youtube = "https://www.youtube.com/@publichealthscotland",
          github = "https://github.com/Public-Health-Scotland"
        )
      )
    )
  ))
  footer <- phs_footer_internal(config = config)
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("phs-footer-social-icon", html))
  expect_true(grepl("linkedin", html))
  expect_true(grepl("facebook", html))
})

test_that("phs_footer_internal hides social media when disabled", {
  config <- phs_config(config = list(
    footer = list(
      social_media = list(enabled = FALSE)
    )
  ))
  footer <- phs_footer_internal(config = config)
  html <- htmltools::renderTags(footer)$html
  expect_false(grepl("phs-footer-social-icon", html))
})

test_that("phs_footer_internal includes OGL logo and license text", {
  footer <- phs_footer_internal()
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("ogl-logo", html))
  expect_true(grepl("Open Government Licence", html))
  expect_true(grepl("phs-footer-ogl-text", html))
})

test_that("phs_footer_internal supports custom social media links", {
  custom <- list(
    social_media = list(
      linkedin = "https://example.com/linkedin",
      facebook = "https://example.com/facebook"
    )
  )
  footer <- phs_footer_internal(custom_content = custom)
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("example.com", html))
})

test_that("phs_footer_internal works with no metadata", {
  footer <- phs_footer_internal()
  html <- htmltools::renderTags(footer)$html
  # Should still render footer structure
  expect_true(grepl("phs-footer-inner", html))
  expect_true(grepl("phs-footer-row", html))
})

test_that("phs_footer_internal version badge links to about page when enabled", {
  config <- phs_config(config = list(
    compliance = list(
      about_app = list(enabled = TRUE)
    )
  ))
  footer <- phs_footer_internal(
    metadata = list(version = "1.0.0"),
    config = config
  )
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("phs-footer-version-badge", html))
  # Should be a link (phs_internal_link creates an anchor with data-phs-link-to)
  expect_true(grepl("1.0.0", html))
})

test_that("phs_footer_internal respects custom OGL license URL", {
  config <- phs_config(config = list(
    footer = list(
      ogl_license_url = "https://custom-license-url.com"
    )
  ))
  footer <- phs_footer_internal(config = config)
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("custom-license-url.com", html))
})

test_that("phs_footer_internal has responsive layout classes", {
  footer <- phs_footer_internal()
  html <- htmltools::renderTags(footer)$html
  expect_true(grepl("phs-footer-row1-left", html))
  expect_true(grepl("phs-footer-row1-right", html))
  expect_true(grepl("phs-footer-row2-left", html))
  expect_true(grepl("phs-footer-row2-right", html))
  expect_true(grepl("phs-footer-row3-left", html))
  expect_true(grepl("phs-footer-row3-right", html))
})
