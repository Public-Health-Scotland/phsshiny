# test-about_pages.R
# Tests for about page generators (about_app, about_data, about_statistics)

# ==============================================================================
# about_app_page
# ==============================================================================

test_that("about_app_page returns NULL when no metadata", {
  result <- about_app_page(config = list(), metadata = list())
  expect_null(result)
})

test_that("about_app_page returns phs_page with description", {
  result <- about_app_page(
    config = list(),
    metadata = list(description = "A test application.")
  )
  expect_s3_class(result, "phs_page")
  expect_equal(result$id, "about")
})

test_that("about_app_page returns phs_page with contact", {
  result <- about_app_page(
    config = list(),
    metadata = list(
      contact = list(name = "Team", email = "team@phs.scot")
    )
  )
  expect_s3_class(result, "phs_page")
  expect_equal(result$id, "about")
})

test_that("about_app_page returns phs_page with both description and contact", {
  result <- about_app_page(
    config = list(),
    metadata = list(
      title = "My App",
      description = "Description of the app.",
      contact = list(name = "Team", email = "team@phs.scot")
    )
  )
  expect_s3_class(result, "phs_page")
  # Title comes from the markdown template's `# Heading` line. The
  # template uses a generic "About this app" rather than interpolating
  # the app title.
  expect_equal(result$title, "About this app")
  expect_equal(result$id, "about")
  expect_equal(result$icon, "info-circle")
})


# ==============================================================================
# about_data_page
# ==============================================================================

test_that("about_data_page returns NULL when no data info", {
  result <- about_data_page(pages = list(), metadata = list())
  expect_null(result)
})

test_that("about_data_page returns phs_page with data_sources", {
  result <- about_data_page(
    pages = list(),
    metadata = list(data_sources = c("SMR01", "SMR04"))
  )
  expect_s3_class(result, "phs_page")
  expect_equal(result$id, "about-data")
})

test_that("about_data_page returns phs_page with update info", {
  result <- about_data_page(
    pages = list(),
    metadata = list(
      data_updated = "2024-06-15",
      update_frequency = "Quarterly"
    )
  )
  expect_s3_class(result, "phs_page")
  expect_equal(result$id, "about-data")
})

test_that("about_data_page extracts table metadata from pages", {
  pages <- list(
    phs_page("Summary",
      phs_section("Data",
        phs_table(
          data.frame(x = 1),
          caption = "Table 1",
          metadata = list(source = "SMR01", coverage = "Scotland")
        )
      )
    )
  )
  result <- about_data_page(pages = pages, metadata = list())
  expect_s3_class(result, "phs_page")
  expect_equal(result$id, "about-data")
})

test_that("about_data_page traverses phs_topic children", {
  pages <- list(
    phs_topic("My Topic",
      phs_page("Sub 1",
        phs_section("Data",
          phs_table(
            data.frame(x = 1),
            caption = "Table A",
            metadata = list(source = "ECOSS")
          )
        )
      ),
      phs_page("Sub 2", phs_text("No tables here"))
    )
  )
  result <- about_data_page(pages = pages, metadata = list())
  expect_s3_class(result, "phs_page")
  expect_equal(result$id, "about-data")
})

test_that("about_data_page has icon 'database'", {
  result <- about_data_page(
    pages = list(),
    metadata = list(data_sources = "SMR01")
  )
  expect_equal(result$icon, "database")
})


# ==============================================================================
# about_statistics_page
# ==============================================================================

test_that("about_statistics_page returns NULL when no stats info", {
  result <- about_statistics_page(metadata = list())
  expect_null(result)
})

test_that("about_statistics_page returns phs_page with stats description", {
  result <- about_statistics_page(
    metadata = list(
      statistics_description = "Rates are age-sex standardised."
    )
  )
  expect_s3_class(result, "phs_page")
  expect_equal(result$id, "statistics")
})

test_that("about_statistics_page has icon 'calculator'", {
  result <- about_statistics_page(
    metadata = list(
      statistics_description = "Standard methodology."
    )
  )
  expect_equal(result$icon, "calculator")
})

test_that("about_statistics_page title is 'About the statistics'", {
  result <- about_statistics_page(
    metadata = list(
      statistics_description = "Standard methodology."
    )
  )
  expect_equal(result$title, "About the statistics")
})


# ==============================================================================
# Integration: About pages in the "About" dropdown
# ==============================================================================

test_that("publication with metadata generates about pages", {
  app <- phs_publication(
    title = "Test Publication",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Summary", phs_text("Content"))),
    metadata = list(
      description = "A test publication.",
      contact = list(name = "Team", email = "team@phs.scot"),
      data_sources = c("SMR01"),
      data_updated = "2024-06-15"
    )
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("data explorer with metadata generates about pages", {
  app <- phs_data_explorer(
    title = "Test Explorer",
    pages = list(phs_page("Summary", phs_text("Content"))),
    metadata = list(
      description = "A test explorer.",
      contact = list(name = "Team", email = "team@phs.scot"),
      data_sources = c("SMR01")
    )
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("about pages disabled via config", {
  app <- phs_publication(
    title = "Test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Summary", phs_text("Hi"))),
    metadata = list(
      description = "Test app.",
      contact = list(email = "test@phs.scot")
    ),
    config = list(
      compliance = list(
        about_app = list(enabled = FALSE),
        about_data = list(enabled = FALSE),
        about_statistics = list(enabled = FALSE)
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})
