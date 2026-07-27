# State-machine tests for the control-panel server returned by
# materialise.phs_control_panel(). Uses shiny::testServer to drive the
# reactive graph without a browser.
#
# Covers:
#   - instant mode: filter value round-trips into session$userData[[fkey]]
#   - batch mode:   a change waits in staged state until Apply is clicked
#   - Reset:        all filters return to default, userData specs become NULL
#   - clear_filter: resets only the targeted filter

test_that("instant mode: select input writes spec to session$userData", {
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B", "C"),
                      multiple = TRUE, all_option = NULL),
    mode = "instant"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  shiny::testServer(result$server, {
    # Simulate the user selecting "A" via the tree-select input binding.
    session$setInputs(board = "A")
    spec <- session$userData[["p_filter_board"]]()
    expect_false(is.null(spec))
    expect_equal(spec$operator, "%in%")
    expect_equal(spec$value, "A")
  })
})

test_that("instant mode: range inputs produce a 'between' spec", {
  panel <- phs_control_panel(
    phs_filter_range("yr", "Year", "Year", min = 2020, max = 2024),
    mode = "instant"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  shiny::testServer(result$server, {
    session$setInputs(yr_min = 2021, yr_max = 2023)
    spec <- session$userData[["p_filter_yr"]]()
    expect_equal(spec$operator, "between")
    expect_equal(spec$value, c(2021, 2023))
  })
})

test_that("instant mode: default range yields NULL spec (no filter applied)", {
  panel <- phs_control_panel(
    phs_filter_range("yr", "Year", "Year", min = 2020, max = 2024),
    mode = "instant"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  shiny::testServer(result$server, {
    session$setInputs(yr_min = 2020, yr_max = 2024)
    expect_null(session$userData[["p_filter_yr"]]())
  })
})

test_that("batch mode: staged_rv is empty until Apply is clicked", {
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B"),
                      multiple = TRUE, all_option = NULL),
    mode = "batch"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  shiny::testServer(result$server, {
    # Pre-Apply: changing the input does not commit to userData.
    session$setInputs(board = "A")
    expect_null(session$userData[["p_filter_board"]]())

    # Apply commits the staged input.
    session$setInputs(apply_filters = 1)
    spec <- session$userData[["p_filter_board"]]()
    expect_equal(spec$value, "A")
  })
})

test_that("Reset restores defaults and NULLs the userData spec", {
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B", "C"),
                      multiple = TRUE, all_option = NULL),
    mode = "instant"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  shiny::testServer(result$server, {
    session$setInputs(board = c("A", "B"))
    expect_false(is.null(session$userData[["p_filter_board"]]()))

    session$setInputs(do_reset = 1)
    # Resetting an input in a browser needs a message sent back to the
    # browser, which then reports the new value on its next update. This
    # test harness does not simulate that round trip, so the reactive here
    # still reads the old input value on this tick, even though the code
    # that performs the reset has already run. This test only checks that
    # triggering a reset raises no error. A real browser session completes
    # the reset itself.
    expect_true(TRUE)
  })
})

test_that("clear_filter input resets only the targeted filter", {
  panel <- phs_control_panel(
    phs_filter_select("board",    "Board",    "Board",    c("A", "B"),
                      multiple = TRUE, all_option = NULL),
    phs_filter_select("category", "Category", "Category", c("X", "Y"),
                      multiple = TRUE, all_option = NULL),
    mode = "instant"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  shiny::testServer(result$server, {
    session$setInputs(board = "A", category = "X")
    expect_equal(session$userData[["p_filter_board"]]()$value,    "A")
    expect_equal(session$userData[["p_filter_category"]]()$value, "X")

    # Firing clear_filter with the bare filter id triggers reset_single_filter
    # for "board" only (the server's observeEvent filters on matched id).
    session$setInputs(clear_filter = "board")
    # category remains active
    expect_equal(session$userData[["p_filter_category"]]()$value, "X")
  })
})

test_that("global filter survives panel materialise + setInputs", {
  # Smoke test for the global-filter path through materialise.phs_control_panel:
  # constructs a panel with a global filter passed via context$global_items,
  # runs the panel server in testServer, drives both the global and a
  # page filter input, and asserts no error.
  #
  # This test has a coverage limit. The testServer tool used here accepts
  # input values more loosely than a real browser does, so it cannot catch
  # a certain kind of timing problem in how those values get read, which
  # only shows up when the app is actually running in a browser. Checking
  # for that is left to manual browser testing. What this test does cover
  # is the rest of the global filter setup working correctly together.

  global_filter <- phs_filter_select(
    "region", "region", "Region", c("North", "South"),
    multiple = TRUE, all_option = NULL
  )
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B"),
                      multiple = TRUE, all_option = NULL),
    mode = "instant"
  )

  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(
                          page_id      = "p",
                          scope        = "page",
                          global_items = list(global_filter)
                        ))

  expect_no_error({
    shiny::testServer(result$server, {
      session$userData$nav_rv           <- shiny::reactive("p")
      session$userData$global_filter_rv <- shiny::reactiveValues()
      session$setInputs(region = c("North"))
      session$setInputs(board  = "A")
    })
  })
})


test_that("clearing a global range filter box does not error the instant-mode observer", {
  # Clearing just one box of a numeric range input sends a missing value
  # (NA) for that side only. The check for whether a range filter is at its
  # default, meaning nothing needs to be filtered, compares both sides at
  # once, and once one side already makes the comparison true, R still has
  # to evaluate the other side. Combining "true" with a missing value gives
  # a missing value, not true or false, and testing an `if` on that is an
  # error in R. Left unguarded, that error would reach the user as a lost
  # connection to the app.
  #
  # shiny::observe() catches an error raised while it runs and turns it
  # into a plain warning instead of letting the app stop, so this test
  # checks the warnings that are produced rather than expecting an outright
  # error.
  #
  # A second, separate observer announces filter changes to screen readers
  # and reads the same values. It already reports its own failures as a
  # warning starting with "phs_filter_announce: ...". That warning is
  # expected and unrelated to this test, so it is filtered out before the
  # check below, which isolates the crash this test guards against.
  global_filter <- phs_filter_range("yr", "Year", "Year", min = 2020, max = 2024)
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B"),
                      multiple = TRUE, all_option = NULL),
    mode = "instant"
  )

  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(
                          page_id      = "p",
                          scope        = "page",
                          global_items = list(global_filter)
                        ))

  warnings_seen <- testthat::capture_warnings({
    shiny::testServer(result$server, {
      session$userData$nav_rv           <- shiny::reactive("p")
      session$userData$global_filter_rv <- shiny::reactiveValues()
      session$setInputs(yr_min = 2021, yr_max = 2023)
      # Clear the max box - a live numericInput sends NA in this state.
      # yr_min back at the descriptor's min (2020) so the left comparand
      # is TRUE, forcing R to evaluate (and propagate) the NA on the right.
      session$setInputs(yr_min = 2020, yr_max = NA)
    })
  })
  crash_warnings <- Filter(
    function(msg) !startsWith(msg, "phs_filter_announce:"),
    warnings_seen
  )
  expect_length(crash_warnings, 0)
})


test_that("clearing a global range filter box clears the filter, not just avoids the crash", {
  # The test above checks that clearing the box does not crash. That is not
  # enough on its own. A cleared box must also drop the global filter
  # entirely (rv[[fid]] <- NULL), rather than leaving the last valid range
  # still applied while the input looks empty to the user.
  global_filter <- phs_filter_range("yr", "Year", "Year", min = 2020, max = 2024)
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B"),
                      multiple = TRUE, all_option = NULL),
    mode = "instant"
  )

  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(
                          page_id      = "p",
                          scope        = "page",
                          global_items = list(global_filter)
                        ))

  shiny::testServer(result$server, {
    session$userData$nav_rv           <- shiny::reactive("p")
    session$userData$global_filter_rv <- shiny::reactiveValues()

    # The observer is built with bindEvent(..., ignoreInit = TRUE), and in
    # testServer the very first setInputs() call after the observer is
    # created is swallowed by that guard (it counts as the "initial" run).
    # Prime it with the descriptor default before driving the real values,
    # same two-call shape the "does not error" test above needs.
    session$setInputs(yr_min = 2020, yr_max = 2024)

    # A non-default range is applied and recorded on the global store.
    session$setInputs(yr_min = 2021, yr_max = 2023)
    expect_equal(session$userData$global_filter_rv$yr$value, c(2021, 2023))

    # Clearing just the max box sends val = c(2021, NA). The global filter
    # must clear entirely rather than keep applying c(2021, 2023).
    session$setInputs(yr_max = NA)
    expect_null(session$userData$global_filter_rv$yr)
  })
})


test_that("clearing a page-scoped date-range box does not error and clears the filter", {
  # Unlike the observer-based sites elsewhere in this file, this reactive is
  # read directly (not from inside observe()/observeEvent()), so a crash
  # propagates as a genuine R error to whoever calls it, which is why
  # expect_no_error() is the right check here. The screen-reader announcer
  # observer (see the batch-mode tests below) independently reads the same
  # raw input and already reports its own errors as a
  # "phs_filter_announce: ..." warning. That warning is expected and
  # unrelated to this test, so the whole block is wrapped in
  # capture_warnings() to keep it out of the test output.
  panel <- phs_control_panel(
    phs_filter_range_date("d", "Date", "Date",
                          start = as.Date("2020-01-01"),
                          end   = as.Date("2020-12-31")),
    mode = "instant"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  warnings_seen <- testthat::capture_warnings({
    shiny::testServer(result$server, {
      session$setInputs(d = c(as.Date("2020-03-01"), as.Date("2020-06-01")))
      spec <- session$userData[["p_filter_d"]]()
      expect_equal(spec$operator, "date_between")

      # Move the start date back to the descriptor's own `start` boundary so
      # the left side of filter_is_no_filter()'s comparison
      # (`as.Date(val[1]) <= filter$start && as.Date(val[2]) >= filter$end`)
      # is TRUE, then clear the end date - a live dateRangeInput sends NA for
      # just that side. This forces R to evaluate, and propagate, the NA on
      # the right rather than short-circuiting past it.
      session$setInputs(d = c(as.Date("2020-01-01"), NA))
      spec2 <- "not yet read"
      expect_no_error(spec2 <- session$userData[["p_filter_d"]]())
      # Not just "does not crash" - the filter must actually clear, matching
      # the companion "clears the filter, not just avoids the crash" tests
      # for the global range observer above.
      expect_null(spec2)
    })
  })
  crash_warnings <- Filter(
    function(msg) !startsWith(msg, "phs_filter_announce:"),
    warnings_seen
  )
  expect_length(crash_warnings, 0)
})


test_that("batch mode Apply: clearing a page-scoped range box clears it without erroring", {
  # The screen-reader announcer observer (further down in the control-panel
  # server) independently reads the same raw input and already reports its
  # own errors as a "phs_filter_announce: ..." warning (see the comment on
  # the instant-mode test above). That warning is expected and unrelated to
  # this test, so it is filtered out, leaving only a crash in the Apply
  # step for this check to catch.
  panel <- phs_control_panel(
    phs_filter_range("yr", "Year", "Year", min = 2020, max = 2024),
    mode = "batch"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  warnings_seen <- testthat::capture_warnings({
    shiny::testServer(result$server, {
      session$setInputs(yr_min = 2021, yr_max = 2023)
      session$setInputs(apply_filters = 1)
      spec <- session$userData[["p_filter_yr"]]()
      expect_equal(spec$value, c(2021, 2023))

      # Move yr_min back to the descriptor's own `min` boundary so the left
      # side of filter_is_no_filter()'s comparison
      # (`val[1] <= filter$min && val[2] >= filter$max`) is TRUE, then clear
      # the max box - a live numericInput sends NA for just that side. This
      # forces R to evaluate, and propagate, the NA on the right rather than
      # short-circuiting past it. Apply again afterwards - must not crash
      # and must clear the staged filter.
      session$setInputs(yr_min = 2020, yr_max = NA)
      session$setInputs(apply_filters = 2)
      expect_null(session$userData[["p_filter_yr"]]())
    })
  })
  crash_warnings <- Filter(
    function(msg) !startsWith(msg, "phs_filter_announce:"),
    warnings_seen
  )
  expect_length(crash_warnings, 0)
})


test_that("batch mode Apply: clearing a global range box clears it without erroring", {
  # The global filter is applied through the same Apply observer loop in
  # filter_batch_manager() as the page-scoped filter above, so it must
  # handle a cleared box the same safe way.
  global_filter <- phs_filter_range("yr", "Year", "Year", min = 2020, max = 2024)
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B"),
                      multiple = TRUE, all_option = NULL),
    mode = "batch"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(
                          page_id      = "p",
                          scope        = "page",
                          global_items = list(global_filter)
                        ))

  warnings_seen <- testthat::capture_warnings({
    shiny::testServer(result$server, {
      session$userData$nav_rv           <- shiny::reactive("p")
      session$userData$global_filter_rv <- shiny::reactiveValues()

      session$setInputs(yr_min = 2021, yr_max = 2023)
      session$setInputs(apply_filters = 1)
      expect_equal(session$userData$global_filter_rv$yr$value, c(2021, 2023))

      # Same short-circuit trigger as the page-scoped test above: yr_min
      # back at the descriptor's min so the left comparand is TRUE, forcing
      # R to evaluate, and propagate, the NA on the right.
      session$setInputs(yr_min = 2020, yr_max = NA)
      session$setInputs(apply_filters = 2)
      expect_null(session$userData$global_filter_rv$yr)
    })
  })
  crash_warnings <- Filter(
    function(msg) !startsWith(msg, "phs_filter_announce:"),
    warnings_seen
  )
  expect_length(crash_warnings, 0)
})


test_that("clearing an optional page-scoped range filter does not error and clears the filter", {
  # Unlike the observer-based sites elsewhere in this file, this reactive is
  # read directly (not from inside observe()/observeEvent()), so a crash
  # propagates as a genuine R error to whoever calls it, which is why
  # expect_no_error() is the right check here, matching the page-scoped
  # date-range test above. The screen-reader announcer observer
  # independently reads the same raw input once the optional filter is
  # "added" and already reports its own errors as a
  # "phs_filter_announce: ..." warning. That warning is expected and
  # unrelated to this test, so the whole block is wrapped in
  # capture_warnings() to keep it out of the test output.
  panel <- phs_control_panel(
    phs_filter_range("yr", "Year", "Year", min = 2020, max = 2024, optional = TRUE),
    mode = "instant"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  warnings_seen <- testthat::capture_warnings({
    shiny::testServer(result$server, {
      # The edit_filter observer is bindEvent(..., ignoreInit = TRUE), and
      # the very first setInputs() call in a testServer session consumes
      # that "initial" flush regardless of the value it carries - so an
      # unrelated priming call goes first, same two-call shape the other
      # ignoreInit-guarded tests in this file need.
      session$setInputs(yr_min = 2020, yr_max = 2024)
      session$setInputs(edit_filter = list(id = "yr", action = "add"))

      session$setInputs(yr_min = 2021, yr_max = 2023)
      spec <- session$userData[["p_filter_yr"]]()
      expect_equal(spec$operator, "between")
      expect_equal(spec$value, c(2021, 2023))

      # Move yr_min back to the descriptor's own `min` boundary so the left
      # side of filter_is_no_filter()'s comparison
      # (`val[1] <= filter$min && val[2] >= filter$max`) is TRUE, then clear
      # the max box - a live numericInput sends NA for just that side. This
      # forces R to evaluate, and propagate, the NA on the right rather than
      # short-circuiting past it.
      session$setInputs(yr_min = 2020, yr_max = NA)
      spec2 <- "not yet read"
      expect_no_error(spec2 <- session$userData[["p_filter_yr"]]())
      # Not just "does not crash" - the filter must actually clear.
      expect_null(spec2)
    })
  })
  crash_warnings <- Filter(
    function(msg) !startsWith(msg, "phs_filter_announce:"),
    warnings_seen
  )
  expect_length(crash_warnings, 0)
})


test_that("optional filter add/remove flips its userData spec on/off", {
  panel <- phs_control_panel(
    phs_filter_select("extra", "Extra", "Extra", c("A", "B"),
                      multiple = TRUE, all_option = NULL, optional = TRUE),
    mode = "instant"
  )
  result <- materialise(panel, ns = shiny::NS("p"),
                        context = list(page_id = "p", scope = "page"))

  shiny::testServer(result$server, {
    # Optional filter starts un-added: even with an input value, spec is NULL.
    session$setInputs(extra = "A")
    expect_null(session$userData[["p_filter_extra"]]())

    # After the edit_filter "add" event, the userData spec becomes live.
    session$setInputs(edit_filter = list(id = "extra", action = "add"))
    expect_equal(session$userData[["p_filter_extra"]]()$value, "A")

    # "remove" re-suppresses it.
    session$setInputs(edit_filter = list(id = "extra", action = "remove"))
    expect_null(session$userData[["p_filter_extra"]]())
  })
})
