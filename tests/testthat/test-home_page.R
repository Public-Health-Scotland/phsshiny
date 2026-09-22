# test-home_page.R
# Tests for phs_home_page constructor and home page integration

# ==============================================================================
# phs_home_page constructor
# ==============================================================================

test_that("phs_home_page creates a phs_page with correct class", {
  hp <- phs_home_page(phs_text("Welcome"))
  expect_s3_class(hp, "phs_page")
  expect_s3_class(hp, "phs_content")
})

test_that("phs_home_page has id='home'", {
  hp <- phs_home_page(phs_text("Welcome"))
  expect_equal(hp$id, "home")
})

test_that("phs_home_page has icon='house'", {
  hp <- phs_home_page(phs_text("Welcome"))
  expect_equal(hp$icon, "house")
})

test_that("phs_home_page default title is 'Home'", {
  hp <- phs_home_page(phs_text("Welcome"))
  expect_equal(hp$title, "Home")
})

test_that("phs_home_page accepts custom title", {
  hp <- phs_home_page(phs_text("Welcome"), title = "Summary")
  expect_equal(hp$title, "Summary")
})

test_that("phs_home_page accepts custom icon", {
  hp <- phs_home_page(phs_text("Welcome"), icon = "speedometer2")
  expect_equal(hp$icon, "speedometer2")
})

test_that("phs_home_page stores children", {
  hp <- phs_home_page(
    phs_text("Welcome"),
    phs_kpi(title = "Cases", value = 100)
  )
  expect_length(hp$children, 2)
})

test_that("phs_home_page with sections", {
  hp <- phs_home_page(
    phs_section(
      "Overview",
      phs_text("Welcome to this app.")
    ),
    phs_section("Key Stats",
      layout = "columns",
      phs_kpi(title = "A", value = 1),
      phs_kpi(title = "B", value = 2)
    )
  )
  expect_length(hp$children, 2)
  expect_s3_class(hp$children[[1]], "phs_section")
  expect_s3_class(hp$children[[2]], "phs_section")
})

test_that("phs_home_page materialises correctly", {
  hp <- phs_home_page(phs_text("Welcome"))
  result <- materialise(hp, context = list(page_index = 1L))
  expect_true(!is.null(result$ui))
  expect_equal(result$page_id, "home")
})


# ==============================================================================
# Home page in phs_publication
# ==============================================================================

test_that("phs_publication requires home_page", {
  expect_error(
    phs_publication(
      title = "Test",
      pages = list(phs_page("Summary", phs_text("Hi")))
    ),
    "home_page"
  )
})

test_that("phs_publication works with home_page", {
  app <- phs_publication(
    title = "Test",
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page("Summary", phs_text("Hi")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_publication accepts phs_page as home_page", {
  app <- phs_publication(
    title = "Test",
    home_page = phs_page("Landing", phs_text("Welcome"), id = "home"),
    pages = list(phs_page("Summary", phs_text("Hi")))
  )
  expect_s3_class(app, "shiny.appobj")
})


# ==============================================================================
# Home page in phs_data_explorer
# ==============================================================================

test_that("phs_data_explorer works without home_page", {
  app <- phs_data_explorer(
    title = "Test",
    pages = list(phs_page("Summary", phs_text("Hi")))
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_data_explorer rejects home_page", {
  # Data explorers are dashboard-style apps; the publication-style home
  # header is not appropriate for the dashboard register, so home_page is
  # not accepted.
  expect_error(
    phs_data_explorer(
      title = "Test",
      home_page = phs_home_page(phs_text("Welcome")),
      pages = list(phs_page("Summary", phs_text("Hi")))
    ),
    "does not accept a home_page"
  )
})

test_that("phs_data_explorer works without home_page", {
  app <- phs_data_explorer(
    title = "Test",
    pages = list(phs_page("Summary", phs_text("Hi")))
  )
  expect_s3_class(app, "shiny.appobj")
})
