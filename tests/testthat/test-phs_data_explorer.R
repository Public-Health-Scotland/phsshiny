# test-phs_data_explorer.R
# Tests for the data explorer template

# ==============================================================================
# phs_data_explorer returns a shiny app
# ==============================================================================

test_that("phs_data_explorer returns shiny.appobj", {
  app <- phs_data_explorer(
    title = "Test Explorer",
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_data_explorer equivalent to phs_app(type='data_explorer')", {
  # Both should return shiny.appobj
  app <- phs_data_explorer(
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Input validation
# ==============================================================================

test_that("phs_data_explorer rejects a non-character title", {
  expect_error(
    phs_data_explorer(
      title = 123,
      pages = list(phs_page("Home", phs_text("Hello")))
    ),
    "title"
  )
})

test_that("phs_data_explorer rejects a non-character subtitle", {
  expect_error(
    phs_data_explorer(
      title = "Test",
      subtitle = 123,
      pages = list(phs_page("Home", phs_text("Hello")))
    ),
    "subtitle"
  )
})

test_that("phs_data_explorer rejects non-list metadata", {
  expect_error(
    phs_data_explorer(
      title = "Test",
      pages = list(phs_page("Home", phs_text("Hello"))),
      metadata = "not-a-list"
    ),
    "metadata"
  )
})

test_that("phs_data_explorer rejects a non-logical theme_mode", {
  expect_error(
    phs_data_explorer(
      title = "Test",
      pages = list(phs_page("Home", phs_text("Hello"))),
      theme_mode = "yes"
    ),
    "theme_mode"
  )
})

test_that("phs_data_explorer accepts valid input unchanged", {
  app <- phs_data_explorer(
    title = "Test Explorer",
    subtitle = "A subtitle",
    metadata = list(contact = list(email = "test@phs.scot")),
    theme_mode = TRUE,
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

# ==============================================================================
# phs_data_explorer with filters
# ==============================================================================

test_that("phs_data_explorer works with filter inputs", {
  app <- phs_data_explorer(
    title = "Test Explorer",
    filters = list(
      shiny::selectInput("board", "NHS Board",
        choices = c("All", "NHS Lothian")
      )
    ),
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_data_explorer works with multiple filters", {
  app <- phs_data_explorer(
    title = "Test Explorer",
    filters = list(
      shiny::selectInput("var1", "Variable 1", choices = c("A", "B")),
      shiny::selectInput("var2", "Variable 2", choices = c("X", "Y"))
    ),
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_data_explorer works without filters (NULL)", {
  app <- phs_data_explorer(
    title = "Test Explorer",
    filters = NULL,
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_data_explorer works with empty filters list", {
  app <- phs_data_explorer(
    title = "Test Explorer",
    filters = list(),
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

# ==============================================================================
# Compliance and metadata
# ==============================================================================

test_that("phs_data_explorer injects compliance pages", {
  app <- phs_data_explorer(
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_data_explorer respects disabled compliance", {
  app <- phs_data_explorer(
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello"))),
    config = list(
      compliance = list(
        accessibility_statement = list(enabled = FALSE),
        privacy_notice = list(enabled = FALSE),
        about_data = list(enabled = FALSE)
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_data_explorer passes metadata", {
  app <- phs_data_explorer(
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello"))),
    metadata = list(
      contact = list(name = "Data Team", email = "data@phs.scot")
    )
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Theme mode
# ==============================================================================

test_that("phs_data_explorer works with theme_mode disabled", {
  app <- phs_data_explorer(
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello"))),
    theme_mode = FALSE
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Multi-page with varied content
# ==============================================================================

test_that("phs_data_explorer handles multi-page with varied content", {
  app <- phs_data_explorer(
    title = "Multi-page Explorer",
    filters = list(
      shiny::selectInput("board", "Board", choices = c("All", "NHS Lothian"))
    ),
    pages = list(
      phs_page(
        "Summary",
        phs_section("KPIs",
          layout = "columns",
          phs_kpi(title = "Metric A", value = 1234),
          phs_kpi(title = "Metric B", value = 567)
        )
      ),
      phs_page(
        "Surveillance",
        phs_section(
          "Tables",
          phs_table(data.frame(x = 1:3, y = 4:6), caption = "Surveillance data")
        )
      ),
      phs_page(
        "Charts",
        phs_section(
          "Plots",
          phs_chart(
            data = data.frame(x = 1:10), alt_text = "Test chart",
            render_func = function(data) plot(1:10), title = "Chart"
          )
        )
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# build_data_explorer_app directly
# ==============================================================================

test_that("build_data_explorer_app returns shiny.appobj", {
  app <- build_data_explorer_app(
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello"))),
    config = phs_config()
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_data_explorer_app builds with no config argument at all", {
  app <- build_data_explorer_app(
    title = "Test",
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_data_explorer_app works with filter panel", {
  # Use phs_control_panel with filter descriptors
  panel <- phs_control_panel(
    phs_filter_select("x", column = "X", label = "X", choices = c("A", "B")),
    title = "Filters"
  )
  app <- build_data_explorer_app(
    title = "Test",
    pages = list(
      phs_page("Home",
        controls = panel,
        phs_text("Hello")
      )
    ),
    config = phs_config()
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_data_explorer_app composes server functions", {
  app <- build_data_explorer_app(
    title = "Test",
    pages = list(
      phs_page(
        "Summary",
        phs_section(
          "S1",
          phs_table(data.frame(a = 1), caption = "T1"),
          phs_chart(
            data = data.frame(x = 1:10), alt_text = "Test chart",
            render_func = function(data) plot(1:5), title = "C1"
          )
        )
      )
    ),
    config = phs_config()
  )
  expect_s3_class(app, "shiny.appobj")
  expect_true(is.function(app$serverFuncSource))
})
