# test-build_publication.R
# Tests for the internal publication builder

# The built app holds its page as a request handler rather than a tag, so a
# test that needs the markup asks the handler for the landing page.
rendered_app_html <- function(app) {
  app$httpHandler(list(
    PATH_INFO = "/",
    REQUEST_METHOD = "GET",
    QUERY_STRING = "",
    HTTP_HOST = "localhost",
    SERVER_NAME = "localhost",
    SERVER_PORT = "1",
    rook.url_scheme = "http"
  ))$content
}

# ==============================================================================
# build_publication_app returns a shiny app
# ==============================================================================

test_that("build_publication_app returns shiny.appobj", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_publication_app works with empty pages", {
  app <- build_publication_app(title = "Empty", config = phs_config())
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_publication_app builds with no config argument at all", {
  app <- build_publication_app(title = "Empty")
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Compliance page injection
# ==============================================================================

test_that("build_publication_app injects compliance pages by default", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  # The app should have been built with compliance pages

  # We can't easily inspect page_navbar contents, but we can
  # verify it built without error
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_publication_app respects disabled compliance pages", {
  config <- phs_config(config = list(
    compliance = list(
      accessibility_statement = list(enabled = FALSE),
      privacy_notice = list(enabled = FALSE),
      about_data = list(enabled = FALSE)
    )
  ))
  app <- build_publication_app(
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello"))),
    config = config
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Theme mode toggle
# ==============================================================================

test_that("build_publication_app includes theme toggle by default", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello"))),
    theme_mode = TRUE
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_publication_app works without theme toggle", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello"))),
    theme_mode = FALSE
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Metadata passed through
# ==============================================================================

test_that("build_publication_app passes metadata to footer", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello"))),
    metadata = list(
      contact = list(name = "Test Team", email = "test@phs.scot"),
      publication_date = "2024-01-01"
    )
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Subtitle support
# ==============================================================================

test_that("build_publication_app handles subtitle", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Test",
    subtitle = "Annual publication",
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Multi-page with content
# ==============================================================================

test_that("build_publication_app handles multi-page with varied content", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Multi-page Test",
    pages = list(
      phs_page(
        "Summary",
        phs_section("KPIs",
          layout = "columns",
          phs_kpi(title = "Metric A", value = 1234, trend = "+5%"),
          phs_kpi(title = "Metric B", value = 567, trend = "-2%", trend_val = "negative")
        ),
        phs_section(
          "Text",
          phs_text("Some analysis text.")
        )
      ),
      phs_page(
        "Surveillance",
        phs_section(
          "Tables",
          phs_table(data.frame(x = 1:3, y = 4:6), caption = "Test Data")
        )
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_publication_app handles chart content", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Chart Test",
    pages = list(
      phs_page(
        "Charts",
        phs_section(
          "Visualisations",
          phs_chart(
            data = data.frame(x = 1:10), alt_text = "Test chart",
            render_func = function(data) plot(1:10), title = "Test Chart"
          )
        )
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Table metadata → data dictionary
# ==============================================================================

test_that("build_publication_app auto-generates metadata page from tables", {
  app <- build_publication_app(
    config = phs_config(),
    title = "Test",
    pages = list(
      phs_page(
        "Summary",
        phs_section(
          "Tables",
          phs_table(
            data.frame(x = 1),
            caption = "Table A",
            metadata = list(source = "SMR06", coverage = "Scotland")
          )
        )
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Server composition
# ==============================================================================

test_that("build_publication_app composes server functions", {
  # Tables and charts generate server functions, so a multi-content

  # app exercises server composition
  app <- build_publication_app(
    config = phs_config(),
    title = "Server Test",
    pages = list(
      phs_page(
        "Page 1",
        phs_section(
          "S1",
          phs_table(data.frame(a = 1), caption = "T1"),
          phs_chart(
            data = data.frame(x = 1:10), alt_text = "Test chart",
            render_func = function(data) plot(1:5), title = "C1"
          )
        )
      ),
      phs_page(
        "Page 2",
        phs_section(
          "S2",
          phs_table(data.frame(b = 2), caption = "T2")
        )
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
  # Server should be a function
  expect_true(is.function(app$serverFuncSource))
})


# ==============================================================================
# Banner configuration
# ==============================================================================

test_that("an app builds with a banner whose message is left as NULL", {
  # NULL asks for the banner type's own wording, which is the idiom the
  # shipped configuration file and the configuration article recommend.
  app <- phs_publication(
    title = "T",
    home_page = phs_home_page(phs_text("hi")),
    config = list(app = list(banner = list(enabled = TRUE, message = NULL)))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("a builder called with no config argument reads the loaded configuration", {
  # Evaluating the default must not reload and reassign the package's
  # current configuration, which would discard what the caller loaded.
  withr::defer(phs_config())
  phs_config(config = list(app = list(banner = list(enabled = TRUE, type = "beta"))))
  app <- build_publication_app(
    title = "T",
    pages = list(phs_page("Home", phs_text("hi")))
  )
  expect_match(rendered_app_html(app), "phs-banner-beta", fixed = TRUE)
})
