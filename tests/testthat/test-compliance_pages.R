# test-compliance_pages.R
# Tests for auto-generated compliance pages

# ==============================================================================
# compliance_accessibility_page
# ==============================================================================

test_that("compliance_accessibility_page returns phs_page", {
  page <- compliance_accessibility_page()
  expect_s3_class(page, "phs_page")
  # Title sourced from the markdown template's `# Heading` line so that
  # editorial maintainers have a single source of truth for page wording.
  expect_equal(page$title, "Accessibility statement")
})

test_that("compliance_accessibility_page has accessibility icon", {
  page <- compliance_accessibility_page()
  expect_equal(page$icon, "universal-access")
})

test_that("compliance_accessibility_page contains accessibility text", {
  page <- compliance_accessibility_page(
    metadata = list(title = "Test App")
  )
  # Check the text content within children
  expect_length(page$children, 1)
  expect_s3_class(page$children[[1]], "phs_text")
  expect_true(grepl("Test App", page$children[[1]]$content))
})

test_that("the accessibility page takes its compliance status from the yaml", {
  # The status is stated only in inst/config/default-config.yml, so a
  # second copy of it in the reading code cannot drift away from it.
  status <- phs_config_get("compliance.accessibility_statement.compliance_status")
  page <- compliance_accessibility_page()
  expect_true(grepl(status, page$children[[1]]$content, fixed = TRUE))
})

test_that("compliance_accessibility_page uses config email", {
  config <- list(
    compliance = list(
      accessibility_statement = list(
        enabled = TRUE,
        contact_email = "custom@phs.scot",
        compliance_status = "fully"
      )
    )
  )
  page <- compliance_accessibility_page(config = config)
  content <- page$children[[1]]$content
  expect_true(grepl("custom@phs.scot", content))
  expect_true(grepl("fully", content))
})


# ==============================================================================
# compliance_privacy_page
# ==============================================================================

test_that("compliance_privacy_page returns phs_page", {
  page <- compliance_privacy_page()
  expect_s3_class(page, "phs_page")
  expect_equal(page$title, "Privacy notice")
})

test_that("compliance_privacy_page has shield icon", {
  page <- compliance_privacy_page()
  expect_equal(page$icon, "shield-check")
})

test_that("compliance_privacy_page includes app title", {
  page <- compliance_privacy_page(
    metadata = list(title = "My Dashboard")
  )
  content <- page$children[[1]]$content
  expect_true(grepl("My Dashboard", content))
})


# compliance_metadata_page removed — superseded by about_data_page()


# ==============================================================================
# extract_table_metadata
# ==============================================================================

test_that("extract_table_metadata finds nested table metadata", {
  pages <- list(
    phs_page(
      "Page 1",
      phs_section(
        "S1",
        phs_table(
          data.frame(a = 1),
          caption = "Table A",
          metadata = list(source = "Source A")
        ),
        phs_table(data.frame(b = 1), caption = "Table B")
      )
    ),
    phs_page(
      "Page 2",
      phs_section(
        "S2",
        phs_table(
          data.frame(c = 1),
          caption = "Table C",
          metadata = list(source = "Source C")
        )
      )
    )
  )

  result <- extract_table_metadata(pages)
  expect_length(result, 2)
  expect_equal(result[[1]]$caption, "Table A")
  expect_equal(result[[2]]$caption, "Table C")
})

test_that("extract_table_metadata returns empty for no metadata", {
  pages <- list(
    phs_page(
      "Page 1",
      phs_section(
        "S1",
        phs_table(data.frame(a = 1))
      )
    )
  )
  result <- extract_table_metadata(pages)
  expect_length(result, 0)
})


# ==============================================================================
# format_table_metadata
# ==============================================================================

test_that("format_table_metadata produces markdown", {
  tm <- list(
    caption = "Test Data",
    metadata = list(source = "SMR06", coverage = "Scotland")
  )
  result <- format_table_metadata(tm)
  expect_true(grepl("Source", result))
  expect_true(grepl("SMR06", result))
  expect_true(grepl("Coverage", result))
  expect_true(grepl("Scotland", result))
})

test_that("format_table_metadata handles empty metadata", {
  tm <- list(caption = "Test", metadata = list())
  result <- format_table_metadata(tm)
  expect_true(grepl("No metadata", result))
})

test_that("format_table_metadata handles NULL metadata", {
  tm <- list(caption = "Test", metadata = NULL)
  result <- format_table_metadata(tm)
  expect_true(grepl("No metadata", result))
})


# ==============================================================================
# compliance_cookies_page
# ==============================================================================

test_that("compliance_cookies_page returns phs_page", {
  page <- compliance_cookies_page()
  expect_s3_class(page, "phs_page")
  expect_equal(page$title, "Cookies")
})

test_that("compliance_cookies_page has cookie icon", {
  page <- compliance_cookies_page()
  expect_equal(page$icon, "cookie")
})

test_that("compliance_cookies_page includes app title", {
  page <- compliance_cookies_page(
    metadata = list(title = "My Dashboard")
  )
  content <- page$children[[1]]$content
  expect_true(grepl("My Dashboard", content))
})

test_that("compliance_cookies_page contains cookies information", {
  page <- compliance_cookies_page()
  content <- page$children[[1]]$content
  expect_true(grepl("Cookies", content))
  expect_true(grepl("cookie", content, ignore.case = TRUE))
})


# ==============================================================================
# compliance_terms_page
# ==============================================================================

test_that("compliance_terms_page returns phs_page", {
  page <- compliance_terms_page()
  expect_s3_class(page, "phs_page")
  expect_equal(page$title, "Terms and conditions")
})

test_that("compliance_terms_page has file-text icon", {
  page <- compliance_terms_page()
  expect_equal(page$icon, "file-text")
})

test_that("compliance_terms_page includes app title", {
  page <- compliance_terms_page(
    metadata = list(title = "Test Application")
  )
  content <- page$children[[1]]$content
  expect_true(grepl("Test Application", content))
})

test_that("compliance_terms_page contains terms information", {
  page <- compliance_terms_page()
  content <- page$children[[1]]$content
  expect_true(grepl("Terms", content))
  expect_true(grepl("Public Health Scotland", content))
})


# ==============================================================================
# compliance_contact_page
# ==============================================================================

test_that("compliance_contact_page returns phs_page", {
  page <- compliance_contact_page()
  expect_s3_class(page, "phs_page")
  expect_equal(page$title, "Contact us")
})

test_that("compliance_contact_page has envelope icon", {
  page <- compliance_contact_page()
  expect_equal(page$icon, "envelope")
})

test_that("compliance_contact_page includes app title", {
  page <- compliance_contact_page(
    metadata = list(title = "My App")
  )
  content <- page$children[[1]]$content
  expect_true(grepl("My App", content))
})

test_that("compliance_contact_page includes contact information from metadata", {
  page <- compliance_contact_page(
    metadata = list(
      title = "Test App",
      contact = list(
        name = "Cancer Team",
        email = "phs.cancer@phs.scot"
      )
    )
  )
  content <- page$children[[1]]$content
  expect_true(grepl("Cancer Team", content))
  expect_true(grepl("phs.cancer@phs.scot", content))
})

test_that("compliance_contact_page works without contact metadata", {
  page <- compliance_contact_page(
    metadata = list(title = "Test App")
  )
  content <- page$children[[1]]$content
  expect_true(grepl("Public Health Scotland", content))
})

test_that("compliance_contact_page contains PHS contact details", {
  page <- compliance_contact_page()
  content <- page$children[[1]]$content
  expect_true(grepl("Public Health Scotland", content))
  expect_true(grepl("publichealthscotland.scot", content))
})
