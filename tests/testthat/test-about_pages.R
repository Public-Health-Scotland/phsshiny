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
      title = "My app",
      description = "Description of the app.",
      contact = list(name = "Team", email = "team@phs.scot")
    )
  )
  expect_s3_class(result, "phs_page")
  # Title comes from the markdown template's `# Heading` line. The
  # template uses a generic "About this app" rather than interpolating
  # the app title.
  expect_equal(result$title, "About the app")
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
    phs_page(
      "Summary",
      phs_section(
        "Data",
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
    phs_topic(
      "My Topic",
      phs_page(
        "Sub 1",
        phs_section(
          "Data",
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


# =============================================================================
# State-file history tables on about-app / about-data
# =============================================================================
# The state-file histories are surfaced as `phs_section()` containing a
# `phs_table()` (paginated, downloadable, no search). The tests below
# exercise the helpers and the integration into the two about-page
# generators.

history_entries_to_df <- phsshiny:::history_entries_to_df
build_history_section <- phsshiny:::build_history_section


test_that("history_entries_to_df returns 0-row df with correct columns when empty", {
  df <- history_entries_to_df(
    entries = list(),
    columns = list(version = "Version", date = "Date", notes = "Notes")
  )
  expect_equal(nrow(df), 0L)
  expect_equal(names(df), c("Version", "Date", "Notes"))
})

test_that("history_entries_to_df maps fields to columns and applies display labels", {
  entries <- list(
    list(version = "1.0.0", date = "2026-05-10", notes = "Initial."),
    list(version = "0.9.0", date = "2025-12-01", notes = "Beta.")
  )
  df <- history_entries_to_df(entries, list(
    version = "Version", date = "Date", notes = "Notes"
  ))
  expect_equal(names(df), c("Version", "Date", "Notes"))
  expect_equal(df$Version, c("1.0.0", "0.9.0"))
  expect_equal(df$Notes, c("Initial.", "Beta."))
})

test_that("history_entries_to_df fills missing optional fields with empty string", {
  # Empty string rather than NA so DT renders the cell as blank in the
  # about-page table (DT's default NA rendering is the literal "NA").
  entries <- list(
    list(version = "1.0.0", date = "2026-05-10"), # missing notes
    list(version = "0.9.0", date = "2025-12-01", notes = "Beta.")
  )
  df <- history_entries_to_df(entries, list(
    version = "Version", date = "Date", notes = "Notes"
  ))
  expect_equal(df$Notes[[1L]], "")
  expect_equal(df$Notes[[2L]], "Beta.")
})

test_that("history_entries_to_df flattens vector-valued fields with '; '", {
  # `sources` in data-history is a character vector; the table cell
  # should be a single string for human readability.
  entries <- list(
    list(date = "2026-05-10", sources = c("SMR01", "NRS Mortality"))
  )
  df <- history_entries_to_df(entries, list(
    date = "Date", sources = "Sources"
  ))
  expect_equal(df$Sources, "SMR01; NRS Mortality")
})

test_that("build_history_section returns NULL when entries are empty", {
  expect_null(build_history_section("app_history", list()))
  expect_null(build_history_section("data_history", list()))
})

test_that("build_history_section returns a phs_section with intro text + phs_table", {
  entries <- list(list(version = "1.0.0", date = "2026-05-10"))
  section <- build_history_section("app_history", entries)
  expect_s3_class(section, "phs_section")
  expect_equal(section$title, "Release history")
  # Children: phs_text intro then phs_table.
  expect_length(section$children, 2L)
  expect_s3_class(section$children[[1L]], "phs_text")
  expect_s3_class(section$children[[2L]], "phs_table")
  # The table opts out of page filters - history isn't filtered data.
  expect_null(section$children[[2L]]$filters)
})

test_that("build_history_section refuses unknown schema names", {
  expect_error(
    build_history_section("nonexistent", list(list(date = "2026-05-10"))),
    "Unknown history display config"
  )
})


test_that("about_app_page appends release-history section when history is non-empty", {
  page <- about_app_page(
    metadata = list(description = "Test app."),
    app_release_history = list(
      list(version = "1.0.0", date = "2026-05-10", notes = "Initial.")
    )
  )
  expect_s3_class(page, "phs_page")
  # Children: phs_text body + Release-history section.
  history_kids <- Filter(function(c) inherits(c, "phs_section"), page$children)
  expect_length(history_kids, 1L)
  expect_equal(history_kids[[1L]]$title, "Release history")
})

test_that("about_app_page renders even when only history exists (no description / contact)", {
  page <- about_app_page(
    metadata = list(),
    app_release_history = list(
      list(version = "1.0.0", date = "2026-05-10")
    )
  )
  expect_s3_class(page, "phs_page")
  # Page exists despite no description / contact - the history alone is
  # enough to justify rendering.
})

test_that("about_app_page is NULL when neither history nor metadata supplied", {
  expect_null(about_app_page(metadata = list()))
})


test_that("about_data_page appends update-history section when history is non-empty", {
  page <- about_data_page(
    pages = list(),
    metadata = list(data_sources = c("SMR01")),
    data_release_history = list(
      list(
        date = "2026-05-10", period_covered = "Q1 2026",
        sources = c("SMR01")
      )
    )
  )
  expect_s3_class(page, "phs_page")
  history_kids <- Filter(
    function(c) inherits(c, "phs_section") && identical(c$title, "Data update history"),
    page$children
  )
  expect_length(history_kids, 1L)
})

test_that("about_data_page renders even when only history exists (no data metadata)", {
  page <- about_data_page(
    pages = list(),
    metadata = list(),
    data_release_history = list(
      list(date = "2026-05-10", period_covered = "Q1 2026")
    )
  )
  expect_s3_class(page, "phs_page")
})

test_that("about_data_page is NULL when neither history nor data metadata supplied", {
  expect_null(about_data_page(pages = list(), metadata = list()))
})
