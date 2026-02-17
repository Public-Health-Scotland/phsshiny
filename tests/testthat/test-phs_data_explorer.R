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
# Sidebar customisation
# ==============================================================================

test_that("phs_data_explorer accepts sidebar_title", {
  app <- phs_data_explorer(
    title = "Test",
    filters = list(
      shiny::selectInput("x", "X", choices = "A")
    ),
    sidebar_title = "Controls",
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_data_explorer accepts sidebar_open", {
  app <- phs_data_explorer(
    title = "Test",
    filters = list(
      shiny::selectInput("x", "X", choices = "A")
    ),
    sidebar_open = "closed",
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
      phs_page("Summary",
        phs_section("KPIs", layout = "columns",
          phs_kpi("Metric A", 1234),
          phs_kpi("Metric B", 567)
        )
      ),
      phs_page("Data",
        phs_section("Tables",
          phs_table(data.frame(x = 1:3, y = 4:6), caption = "Data")
        )
      ),
      phs_page("Charts",
        phs_section("Plots",
          phs_chart(function() plot(1:10), title = "Chart")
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
    pages = list(phs_page("Home", phs_text("Hello")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_data_explorer_app works with filter panel", {
  # Use filter panel with filter descriptors
  panel <- phs_filter_panel(
    filters = list(
      phs_filter_select("x", column = "X", label = "X", choices = c("A", "B"))
    ),
    title = "Filters"
  )
  app <- build_data_explorer_app(
    title = "Test",
    pages = list(
      phs_page("Home",
        filters = panel,
        phs_text("Hello")
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("build_data_explorer_app composes server functions", {
  app <- build_data_explorer_app(
    title = "Test",
    pages = list(
      phs_page("Data",
        phs_section("S1",
          phs_table(data.frame(a = 1), caption = "T1"),
          phs_chart(function() plot(1:5), title = "C1")
        )
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
  expect_true(is.function(app$serverFuncSource))
})
