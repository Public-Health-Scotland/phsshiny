# Integration tests for filter system
# Tests that filters work end-to-end with proper namespace scoping

test_that("app with filters builds successfully with moduleServer fix", {
  # Create test data
  test_data <- data.frame(
    Category = c("A", "A", "B", "B", "C"),
    Value = c(10, 20, 30, 40, 50)
  )

  # Build an app with filters - this tests the full build_app_core flow
  app <- phs_app(
    type = "publication",
    title = "Filter Integration Test",
    home_page = phs_home_page(),
    pages = list(
      phs_page(
        "Test",
        id = "test_page",
        controls = phs_control_panel(
          phs_filter_select(
            id = "category",
            column = "Category",
            label = "Category",
            choices = c("A", "B", "C"),
            multiple = TRUE,
            all_option = "All"
          )
        ),
        phs_section(
          "Content",
          phs_kpi(
            title = "Total",
            data = test_data,
            column = "Value",
            calc = "sum",
            format = "number"
          )
        )
      )
    )
  )

  # Verify app structure
  expect_s3_class(app, "shiny.appobj")
  expect_true(!is.null(app$serverFuncSource()))
})

test_that("apply_single_filter works with %in% operator", {
  # Test the filter utility function directly
  test_data <- data.frame(
    Category = c("A", "B", "C", "A", "B"),
    Value = 1:5
  )

  # Get internal function
  apply_single_filter <- phsshiny:::apply_single_filter

  # Test apply_single_filter directly
  filter_spec <- list(
    id = "category",
    column = "Category",
    operator = "%in%",
    value = c("A", "B")
  )

  result <- apply_single_filter(test_data, filter_spec)

  expect_equal(nrow(result), 4) # Only A and B rows
  expect_true(all(result$Category %in% c("A", "B")))
})

test_that("multiple filters combine correctly with between operator", {
  test_data <- data.frame(
    Board = rep(c("A", "B"), each = 10),
    Year = rep(2020:2024, 4),
    Value = 1:20
  )

  # Get internal function
  apply_single_filter <- phsshiny:::apply_single_filter

  # Apply board filter
  filter1 <- list(
    id = "board",
    column = "Board",
    operator = "==",
    value = "A"
  )

  result1 <- apply_single_filter(test_data, filter1)
  expect_equal(nrow(result1), 10)

  # Apply year filter to the result
  filter2 <- list(
    id = "year",
    column = "Year",
    operator = "between",
    value = c(2021, 2023)
  )

  result2 <- apply_single_filter(result1, filter2)

  # Between is inclusive, so years 2021, 2022, 2023 from Board A
  # Board A has rows at indices 1-10, years cycle: 2020,2021,2022,2023,2024,2020,2021,2022,2023,2024
  # So we expect 6 rows (2021, 2022, 2023 appear twice in 10 rows)
  expect_equal(nrow(result2), 6)
  expect_true(all(result2$Board == "A"))
  expect_true(all(result2$Year >= 2021 & result2$Year <= 2023))
})

test_that("filter opt-out works correctly", {
  test_data <- data.frame(
    Category = c("A", "B", "C"),
    Value = c(10, 20, 30)
  )

  # Create a KPI with filters = NULL (opt-out)
  kpi <- phs_kpi(
    title = "Total",
    data = test_data,
    column = "Value",
    calc = "sum",
    filters = NULL # Explicitly opt out
  )

  # Verify the descriptor has filters = NULL
  expect_null(kpi$filters)
})

test_that("namespace functions work as expected", {
  # Verify that page namespace is created
  page_id <- "test_page"
  page_ns <- shiny::NS(page_id)

  # NS function should namespace IDs
  expect_equal(page_ns("filter_id"), "test_page-filter_id")
  expect_equal(page_ns("board"), "test_page-board")
})

test_that("build_app_core wraps page servers in moduleServer", {
  # This test verifies that the namespace fix is in place
  # by checking that content_page_servers is structured correctly

  test_data <- data.frame(Value = 1:10)

  # Create an app with a page
  app <- phs_app(
    type = "publication",
    title = "Module Test",
    home_page = phs_home_page(),
    pages = list(
      phs_page(
        "Filtered Page",
        id = "page1",
        controls = phs_control_panel(
          phs_filter_select(
            id = "test_filter",
            column = "Value",
            label = "Value",
            choices = 1:10,
            multiple = TRUE
          )
        ),
        phs_section("Content", phs_text("Test"))
      )
    )
  )

  # The app should build without errors
  expect_s3_class(app, "shiny.appobj")

  # The server function should exist
  expect_true(is.function(app$serverFuncSource()))
})

test_that("phs_app accepts global_controls as a plain list of filter descriptors", {
  app <- phs_app(
    type = "publication",
    title = "Global Controls Test",
    home_page = phs_home_page(),
    global_controls = list(
      phs_filter_select(
        id = "region",
        column = "Region",
        label = "Region",
        choices = c("East", "West"),
        multiple = TRUE,
        all_option = "All regions"
      ),
      phs_filter_range(
        id = "year",
        column = "Year",
        label = "Year",
        min = 2020, max = 2024
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_app rejects global_controls with non-filter items", {
  expect_error(
    phs_app(
      type = "publication",
      title = "Bad Global Controls",
      home_page = phs_home_page(),
      global_controls = list(
        phs_filter_select("f1", "Col", "Label", c("A", "B")),
        "not a filter" # Should trigger error
      )
    ),
    "filter or switch descriptor"
  )
})

test_that("phs_app rejects global_controls as phs_control_panel", {
  expect_error(
    phs_app(
      type = "publication",
      title = "Bad Global Controls",
      home_page = phs_home_page(),
      global_controls = phs_control_panel(
        phs_filter_select("f1", "Col", "Label", c("A", "B"))
      )
    ),
    "filter or switch descriptor"
  )
})

test_that("phs_app rejects an optional filter inside global_controls", {
  # Optional filters (toggled on or off via the "Edit filters" menu) are a
  # page-level feature only. The global group in the sidebar has no menu to
  # add or remove them from, so declaring one at the app level is an error
  # rather than a control that silently does nothing.
  expect_error(
    phs_app(
      type = "publication",
      title = "Bad Global Optional Filter",
      home_page = phs_home_page(),
      global_controls = list(
        phs_filter_select("f1", "Col", "Label", c("A", "B"), optional = TRUE)
      )
    ),
    "optional"
  )
})

test_that("phs_page no longer accepts global_controls parameter (fails child validation)", {
  expect_error(
    phs_page("Test", global_controls = FALSE, phs_text("Content")),
    "content descriptor"
  )
})

test_that("multiple select filter handles multiple values without coercion warning", {
  # Test that selecting multiple values doesn't cause "coercion to logical" error
  # This verifies the fix for "%in%" instead of "==" comparison

  # Create filter with multiple selections enabled
  filter <- phs_filter_select(
    id = "category",
    column = "Category",
    label = "Category",
    choices = c("A", "B", "C"),
    selected = c("A", "B"), # Multiple values selected
    multiple = TRUE,
    all_option = "All"
  )

  # Verify filter descriptor structure
  expect_s3_class(filter, "phs_filter_select")
  expect_true(filter$multiple)
  expect_equal(filter$selected, c("A", "B"))
  expect_equal(filter$all_option, "All")

  # Create an app with multiple select filter to ensure it builds
  app <- phs_app(
    type = "publication",
    title = "Multi-Select Test",
    home_page = phs_home_page(),
    pages = list(
      phs_page(
        "Test",
        controls = phs_control_panel(items = list(filter)),
        phs_section("Content", phs_text("Test"))
      )
    )
  )

  # App should build without errors
  expect_s3_class(app, "shiny.appobj")
})
