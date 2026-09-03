# test-phs_app.R
# Integration tests for the app entry point

# ==============================================================================
# phs_app validation
# ==============================================================================

test_that("phs_app rejects invalid type", {
  expect_error(
    phs_app(type = "invalid", title = "Test"),
    "type"
  )
})

test_that("phs_app rejects missing title", {
  expect_error(
    phs_app(type = "publication"),
    "title"
  )
})

test_that("phs_app rejects non-string title", {
  expect_error(
    phs_app(type = "publication", title = 123),
    "title"
  )
})

test_that("phs_app rejects non-logical theme_mode", {
  expect_error(
    phs_app(type = "publication", title = "Test", theme_mode = "yes"),
    "theme_mode"
  )
})

test_that("phs_app publication requires home_page", {
  expect_error(
    phs_app(
      type = "publication",
      title = "Test",
      pages = list(phs_page("Summary", phs_text("Hi")))
    ),
    "home_page"
  )
})

test_that("phs_app rejects non-phs_page home_page", {
  expect_error(
    phs_app(
      type = "publication",
      title = "Test",
      home_page = "not a page"
    ),
    "home_page"
  )
})

test_that("phs_app rejects non-phs_page/phs_topic items in pages", {
  expect_error(
    phs_app(
      type = "publication",
      title = "Test",
      home_page = phs_home_page(phs_text("Hi")),
      pages = list("not a page")
    ),
    "phs_page.*phs_topic"
  )
})


# ==============================================================================
# phs_app returns a Shiny app
# ==============================================================================

test_that("phs_app returns a shiny.appobj", {
  app <- phs_app(
    type = "publication",
    title = "Test Publication",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(
      phs_page("Summary", phs_text("Hello world"))
    )
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_publication is equivalent to phs_app(type='publication')", {
  app <- phs_publication(
    title = "Test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Summary", phs_text("Hi")))
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# phs_app data explorer type
# ==============================================================================

test_that("phs_app data_explorer type returns shiny.appobj", {
  app <- phs_app(
    type = "data_explorer",
    title = "Test Explorer",
    pages = list(phs_page("Home", phs_text("Hi")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_app data_explorer type works without home_page", {
  app <- phs_app(
    type = "data_explorer",
    title = "Test Explorer",
    pages = list(phs_page("Summary", phs_text("Hi")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_app data_explorer type rejects home_page", {
  # Cross-mode-strict validation: data explorers are dashboard-style apps
  # and reject the publication-style home header at the app entry point.
  expect_error(
    phs_app(
      type = "data_explorer",
      title = "Test Explorer",
      home_page = phs_home_page(phs_text("Welcome")),
      pages = list(phs_page("Summary", phs_text("Hi")))
    ),
    "does not accept a home_page"
  )
})

test_that("phs_app data_explorer type works without home_page", {
  app <- phs_app(
    type = "data_explorer",
    title = "Test Explorer",
    pages = list(phs_page("Summary", phs_text("Hi")))
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Config integration
# ==============================================================================

test_that("phs_app passes config overrides", {
  # Disable compliance pages via config
  app <- phs_app(
    type = "publication",
    title = "Test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Summary", phs_text("Hi"))),
    config = list(
      compliance = list(
        accessibility_statement = list(enabled = FALSE),
        privacy_notice = list(enabled = FALSE),
        about_app = list(enabled = FALSE),
        about_data = list(enabled = FALSE),
        about_statistics = list(enabled = FALSE)
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# phs_app with metadata
# ==============================================================================

test_that("phs_app accepts metadata", {
  app <- phs_app(
    type = "publication",
    title = "Test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Summary", phs_text("Hi"))),
    metadata = list(
      contact = list(name = "Test Team", email = "test@phs.scot"),
      publication_date = "2024-01-01"
    )
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# phs_app with theme_mode disabled
# ==============================================================================

test_that("phs_app works with theme_mode disabled", {
  app <- phs_app(
    type = "publication",
    title = "Test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Summary", phs_text("Hi"))),
    theme_mode = FALSE
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# phs_app with topics in pages
# ==============================================================================

test_that("phs_app accepts phs_topic in pages", {
  app <- phs_app(
    type = "publication",
    title = "Test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(
      phs_topic(
        "Data",
        phs_page("Table 1", phs_text("Hi")),
        phs_page("Table 2", phs_text("Hello"))
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})
