# Tests for filter descriptors
# Tests all 5 filter types: select, range, date_range, checkbox_group, custom

test_that("phs_filter_select creates valid descriptor", {
  filter <- phs_filter_select(
    id = "board",
    column = "Board",
    label = "NHS Board",
    choices = c("Lothian", "GGC"),
    selected = "Lothian",
    multiple = TRUE,
    all_option = "All"
  )

  expect_s3_class(filter, c("phs_filter_select", "phs_filter", "phs_descriptor"))
  expect_equal(filter$id, "board")
  expect_equal(filter$column, "Board")
  expect_equal(filter$label, "NHS Board")
  # Choices stored clean (the "All" tree branch is added at materialise time)
  expect_equal(filter$choices, c("Lothian", "GGC"))
  expect_equal(filter$selected, "Lothian")
  expect_true(filter$multiple)
  expect_equal(filter$all_option, "All")
})

test_that("phs_filter_select stores new tree-select parameters", {
  filter <- phs_filter_select(
    id = "board", column = "Board", label = "Board",
    choices = c("A", "B", "C", "D", "E", "F"),
    multiple = TRUE,
    search = FALSE,
    expand_level = 2L,
    max_select = 3L,
    max_select_counter = FALSE,
    placeholder = "Pick boards"
  )

  expect_false(filter$search)
  expect_equal(filter$expand_level, 2L)
  expect_equal(filter$max_select, 3L)
  expect_false(filter$max_select_counter)
  expect_equal(filter$placeholder, "Pick boards")
})

test_that("phs_filter_select drops multi-select-only params on single-select", {
  # `max_select` is meaningless without multiple selection. Mirroring how
  # `all_option` is silently dropped keeps the parameter list clean when
  # callers flip `multiple` from TRUE to FALSE.
  filter <- phs_filter_select(
    id = "metric", column = "Metric", label = "Metric",
    choices = c("a", "b", "c"),
    multiple = FALSE,
    max_select = 5L
  )
  expect_null(filter$max_select)
  expect_null(filter$all_option)
})

test_that("phs_filter_select renders search input above 5 leaves", {
  # `build_tree_select_inner()` auto-suppresses the search box for short
  # lists; the threshold is "more than 5 leaves". This test pins the
  # behaviour at the filter-rendering boundary.
  long <- phs_filter_select(
    id = "x", column = "x", label = "x",
    choices = c("a", "b", "c", "d", "e", "f"),
    multiple = TRUE
  )
  html <- htmltools::renderTags(materialise(long)$ui)$html
  expect_match(html, "phs-tree-select-search")

  short <- phs_filter_select(
    id = "y", column = "y", label = "y",
    choices = c("a", "b", "c"),
    multiple = TRUE
  )
  html <- htmltools::renderTags(materialise(short)$ui)$html
  expect_false(grepl("phs-tree-select-search", html, fixed = TRUE))
})

test_that("phs_filter_select max_select wires data-max-select attribute", {
  filter <- phs_filter_select(
    id = "x", column = "x", label = "x",
    choices = c("a", "b", "c", "d", "e", "f"),
    multiple = TRUE,
    max_select = 3L
  )
  html <- htmltools::renderTags(materialise(filter)$ui)$html
  expect_match(html, 'data-max-select="3"')
  expect_match(html, "data-max-select-counter")
})

test_that("filter descriptors inherit from their primitive input classes", {
  # Class-chain delegation — filters extend phs_input_* primitives so that
  # inherits() checks, S3 dispatch and shared helpers recognise them as
  # inputs. See R/phs_filters.R.
  sel <- phs_filter_select("board", "Board", "Board", choices = c("A", "B"))
  expect_true(inherits(sel, "phs_input_select"))
  expect_true(inherits(sel, "phs_input"))
  expect_true(inherits(sel, "phs_filter"))

  rng <- phs_filter_range("year", "Year", "Year", min = 2000, max = 2024)
  expect_true(inherits(rng, "phs_input_range"))
  expect_true(inherits(rng, "phs_input"))
  expect_true(inherits(rng, "phs_filter"))

  dr <- phs_filter_date_range(
    "d", "Date", "Date",
    start = "2020-01-01", end = "2024-12-31"
  )
  expect_true(inherits(dr, "phs_input_date_range"))
  expect_true(inherits(dr, "phs_input"))
  expect_true(inherits(dr, "phs_filter"))

  # Custom filter has no primitive equivalent — intentionally does not
  # extend phs_input.
  cust <- phs_filter_custom(
    "c", "Custom",
    ui = function(ns) shiny::checkboxInput(ns("c"), "ok", FALSE),
    filter_func = function(df, v) df
  )
  expect_false(inherits(cust, "phs_input"))
  expect_true(inherits(cust, "phs_filter"))
})

test_that("phs_filter_select validates inputs", {
  expect_error(
    phs_filter_select(
      id = 123,  # Invalid: not character
      column = "Board",
      label = "Board",
      choices = c("A", "B")
    ),
    "must be a character"
  )

  expect_error(
    phs_filter_select(
      id = "board",
      column = "Board",
      label = "Board",
      choices = c("A", "B"),
      multiple = "yes"  # Invalid: not logical
    ),
    "must be TRUE or FALSE"
  )

  # Requires choices or data
  expect_error(
    phs_filter_select(id = "b", column = "B", label = "B"),
    "Either 'choices' or 'data' must be provided"
  )
})

test_that("phs_filter_select auto-derives choices from data", {
  df <- data.frame(Board = c("GGC", "Lothian", "GGC", "Tayside"),
                   stringsAsFactors = FALSE)
  filter <- phs_filter_select(
    id = "board", column = "Board", label = "Board",
    data = df
  )
  # Unique sorted values from column
  expect_equal(filter$choices, c("GGC", "Lothian", "Tayside"))
})

test_that("phs_filter_select without all_option defaults selected to first choice", {
  filter <- phs_filter_select(
    id = "board",
    column = "Board",
    label = "Board",
    choices = c("Lothian", "GGC"),
    all_option = NULL
  )

  expect_equal(filter$choices, c("Lothian", "GGC"))
  expect_equal(filter$selected, "Lothian")  # Defaults to first choice
  expect_null(filter$all_option)
})

test_that("phs_filter_select single-select silently drops all_option", {
  filter <- phs_filter_select(
    id = "board",
    column = "Board",
    label = "Board",
    choices = c("Lothian", "GGC"),
    all_option = "All Boards"  # ignored: multiple defaults to FALSE
  )
  expect_null(filter$all_option)
  expect_equal(filter$selected, "Lothian")  # first choice, single-select
})

test_that("phs_filter_select supports multiple selection", {
  filter <- phs_filter_select(
    id = "boards",
    column = "Board",
    label = "Boards",
    choices = c("A", "B", "C"),
    selected = c("A", "B"),
    multiple = TRUE
  )

  expect_true(filter$multiple)
  expect_equal(filter$selected, c("A", "B"))
})

test_that("phs_filter_select multi-select without all_option defaults to all choices", {
  filter <- phs_filter_select(
    id = "boards",
    column = "Board",
    label = "Boards",
    choices = c("A", "B", "C"),
    multiple = TRUE,
    all_option = NULL
  )

  # Without all_option, all choices selected by default
  expect_equal(filter$selected, c("A", "B", "C"))
})

test_that("phs_filter_select multi-select with all_option defaults to all choices", {
  filter <- phs_filter_select(
    id = "boards",
    column = "Board",
    label = "Boards",
    choices = c("A", "B", "C"),
    multiple = TRUE
    # all_option = "All" by default
  )

  expect_equal(filter$all_option, "All")
  expect_equal(filter$selected, c("A", "B", "C"))
})

test_that("phs_filter_range creates valid descriptor", {
  filter <- phs_filter_range(
    id = "year",
    column = "Year",
    label = "Year Range",
    min = 2020,
    max = 2024,
    value = c(2021, 2023),
    step = 1
  )

  expect_s3_class(filter, c("phs_filter_range", "phs_filter", "phs_descriptor"))
  expect_equal(filter$id, "year")
  expect_equal(filter$column, "Year")
  expect_equal(filter$min, 2020)
  expect_equal(filter$max, 2024)
  expect_equal(filter$value, c(2021, 2023))
  expect_equal(filter$step, 1)
})

test_that("phs_filter_range validates inputs", {
  expect_error(
    phs_filter_range(
      id = "year",
      column = "Year",
      label = "Year",
      min = 2024,  # Invalid: min >= max
      max = 2020,
      value = c(2021, 2023)
    ),
    "min must be less than max"
  )

  expect_error(
    phs_filter_range(
      id = "year",
      column = "Year",
      label = "Year",
      min = 2020,
      max = 2024,
      value = c(2021)  # Invalid: length 1
    ),
    "value must be a numeric vector of length 2"
  )

  # Note: The function doesn't validate that value is within min/max bounds
  # This is intentional to allow flexibility
})

test_that("phs_filter_date_range creates valid descriptor", {
  filter <- phs_filter_date_range(
    id = "dates",
    column = "Date",
    label = "Date Range",
    start = as.Date("2020-01-01"),
    end = as.Date("2024-12-31"),
    value = c(as.Date("2021-01-01"), as.Date("2023-12-31"))
  )

  expect_s3_class(filter, c("phs_filter_date_range", "phs_filter", "phs_descriptor"))
  expect_equal(filter$id, "dates")
  expect_equal(filter$column, "Date")
  expect_equal(filter$start, as.Date("2020-01-01"))
  expect_equal(filter$end, as.Date("2024-12-31"))
  expect_equal(filter$value, c(as.Date("2021-01-01"), as.Date("2023-12-31")))
})

test_that("phs_filter_date_range validates date inputs", {
  # Note: Date validation happens via inherits() check, not validate_date
  # Character strings are automatically converted to Date by as.Date
  # So we test the actual date range validation instead

  expect_error(
    phs_filter_date_range(
      id = "dates",
      column = "Date",
      label = "Date",
      start = as.Date("2024-01-01"),
      end = as.Date("2020-12-31"),  # Invalid: start >= end
      value = c(as.Date("2021-01-01"), as.Date("2023-12-31"))
    ),
    "start must be before end"
  )
})

test_that("phs_filter_select multi-select replaces checkbox_group pattern", {
  filter <- phs_filter_select(
    id = "quarters",
    column = "Quarter",
    label = "Quarters",
    choices = c("Q1", "Q2", "Q3", "Q4"),
    selected = c("Q1", "Q2"),
    multiple = TRUE,
    all_option = NULL
  )

  expect_s3_class(filter, c("phs_filter_select", "phs_filter", "phs_descriptor"))
  expect_equal(filter$id, "quarters")
  expect_equal(filter$column, "Quarter")
  expect_equal(filter$choices, c("Q1", "Q2", "Q3", "Q4"))
  expect_equal(filter$selected, c("Q1", "Q2"))
  expect_true(filter$multiple)
  expect_null(filter$all_option)
})

test_that("phs_filter_custom creates valid descriptor", {
  ui_func <- function(ns) {
    shiny::checkboxInput(ns("test"), "Test", FALSE)
  }

  filter_func <- function(df, value) {
    if (value) df[df$x > 10, ] else df
  }

  filter <- phs_filter_custom(
    id = "custom",
    label = "Custom Filter",
    ui = ui_func,
    filter_func = filter_func,
    column = "x"
  )

  expect_s3_class(filter, c("phs_filter_custom", "phs_filter", "phs_descriptor"))
  expect_equal(filter$id, "custom")
  expect_equal(filter$label, "Custom Filter")
  expect_equal(filter$column, "x")
  expect_type(filter$ui, "closure")
  expect_type(filter$filter_func, "closure")
})

test_that("phs_filter_custom validates functions", {
  expect_error(
    phs_filter_custom(
      id = "custom",
      label = "Custom",
      ui = "not a function",  # Invalid
      filter_func = function(df, val) df
    ),
    "must be a function"
  )

  expect_error(
    phs_filter_custom(
      id = "custom",
      label = "Custom",
      ui = function(ns) shiny::div(),
      filter_func = "not a function"  # Invalid
    ),
    "must be a function"
  )
})

test_that("phs_filter_custom column is optional", {
  filter <- phs_filter_custom(
    id = "custom",
    label = "Custom",
    ui = function(ns) shiny::div(),
    filter_func = function(df, val) df
    # No column specified
  )

  expect_null(filter$column)
})


# ==============================================================================
# phs_filter_custom: reset_func + heuristic
# ==============================================================================
# The reset path for phs_filter_custom auto-handles the four common
# default-value shapes (logical scalar, numeric, character scalar,
# character vector) via a type-shape heuristic. Anything else needs an
# explicit reset_func; the descriptor refuses non-function reset_func
# and the materialiser warns at startup when neither path is set up.

test_that("phs_filter_custom: reset_func defaults to NULL", {
  f <- phs_filter_custom("c", "C", ui = function(ns) shiny::div(),
                          filter_func = function(d, v) d)
  expect_null(f$reset_func)
})

test_that("phs_filter_custom: reset_func accepts a function", {
  rf <- function(session, value) {
    shiny::updateDateInput(session, "c", value = value)
  }
  f <- phs_filter_custom("c", "C", ui = function(ns) shiny::div(),
                          filter_func = function(d, v) d,
                          default_value = as.Date("2020-01-01"),
                          reset_func    = rf)
  expect_identical(f$reset_func, rf)
})

test_that("phs_filter_custom: reset_func rejects non-function", {
  expect_error(
    phs_filter_custom("c", "C", ui = function(ns) shiny::div(),
                       filter_func = function(d, v) d,
                       reset_func  = "not a function"),
    "must be a function"
  )
})

test_that("custom_filter_default_is_auto_handled accepts the four heuristic shapes", {
  is_auto <- phsshiny:::custom_filter_default_is_auto_handled

  # Logical scalar
  expect_true(is_auto(FALSE))
  expect_true(is_auto(TRUE))

  # Numeric (any length)
  expect_true(is_auto(0))
  expect_true(is_auto(c(1, 2, 3)))

  # Character (scalar OR vector)
  expect_true(is_auto(""))
  expect_true(is_auto(c("A", "B")))

  # NULL (treated as FALSE downstream, so still auto-handled)
  expect_true(is_auto(NULL))

  # Anything else: NOT auto-handled
  expect_false(is_auto(as.Date("2020-01-01")))
  expect_false(is_auto(as.POSIXct("2020-01-01")))
  expect_false(is_auto(factor("a")))
  expect_false(is_auto(list(a = 1)))
  expect_false(is_auto(c(TRUE, FALSE)))   # logical vector ≠ logical scalar
})

test_that("materialise.phs_filter_custom warns when default isn't auto-handled and no reset_func", {
  # Date default + no reset_func -> heuristic can't reset, warning fires
  f_bad <- phs_filter_custom(
    id            = "since",
    label         = "Since",
    ui            = function(ns) shiny::dateInput(ns("since"), "Since",
                                                   value = as.Date("2020-01-01")),
    filter_func   = function(df, value) df,
    default_value = as.Date("2020-01-01")
  )
  expect_warning(materialise(f_bad), "reset heuristic doesn't auto-handle")

  # Same descriptor but with reset_func: no warning.
  f_good <- phs_filter_custom(
    id            = "since",
    label         = "Since",
    ui            = function(ns) shiny::dateInput(ns("since"), "Since",
                                                   value = as.Date("2020-01-01")),
    filter_func   = function(df, value) df,
    default_value = as.Date("2020-01-01"),
    reset_func    = function(session, value) {
      shiny::updateDateInput(session, "since", value = value)
    }
  )
  expect_no_warning(materialise(f_good))

  # Auto-handled default (FALSE) should not warn either.
  f_ok <- phs_filter_custom(
    id            = "x",
    label         = "X",
    ui            = function(ns) shiny::checkboxInput(ns("x"), "X", FALSE),
    filter_func   = function(df, value) df,
    default_value = FALSE
  )
  expect_no_warning(materialise(f_ok))
})

test_that("reset_phs_filter_custom routes through reset_func when supplied", {
  # Capture invocations into a local list — exercising the routing without
  # needing a real Shiny session. The contract is just "if reset_func is
  # set, call it with (session, value) and return invisibly".
  invocations <- list()
  rf <- function(session, value) {
    invocations[[length(invocations) + 1L]] <<- list(session = session,
                                                     value   = value)
  }
  f <- phs_filter_custom("c", "C", ui = function(ns) shiny::div(),
                          filter_func   = function(d, v) d,
                          default_value = as.Date("2020-01-01"),
                          reset_func    = rf)
  fake_session <- list(stub = TRUE)
  phsshiny:::reset_phs_filter_custom(fake_session, f, as.Date("2020-01-01"))
  expect_length(invocations, 1L)
  expect_identical(invocations[[1L]]$session, fake_session)
  expect_equal(invocations[[1L]]$value, as.Date("2020-01-01"))
})
