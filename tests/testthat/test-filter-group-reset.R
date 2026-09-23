# Each sidebar group resets only its own filters, so a reader can clear page
# filters without losing the filters that apply to every page.
#
# reset_single_filter() only reaches the browser through
# session$sendInputMessage(), which shiny::testServer() does not feed back
# into input. So the assertions here watch state the reset handler writes
# directly (added_rv, gating an optional filter's own userData reactive,
# and the global filter store) rather than the raw input value, the same
# limitation test-control_panel_server.R's "Reset" test notes. The board
# filter below is optional for this reason. Its own userData reactive
# reads added_rv directly, so a group reset shows up without needing that
# round trip.
#
# Every test sets up session$userData$nav_rv and global_filter_rv before
# touching input, because the panel always wires an observer that restores
# the global ("year") filter's input on navigation to this page. That
# observer errors without a nav_rv in place, even in a test that never
# exercises the global filter itself.
#
# The edit_filter and reset_group observers are ignoreInit-guarded, and the
# very first setInputs() call in a testServer session consumes that initial
# flush regardless of which input it carries (the same shape the "optional
# filter" test in test-control_panel_server.R needs), so each test below
# opens with an unrelated priming call.

group_panel <- function(mode = "instant") {
  materialise(
    phs_control_panel(
      phs_filter_select("board", "Board", "Board", c("A", "B"),
        multiple = TRUE, optional = TRUE
      ),
      mode = mode
    ),
    ns = shiny::NS("p"),
    context = list(
      page_id = "p", scope = "page", content_page_count = 2L,
      global_items = list(
        phs_filter_select("year", "Year", "Year", c("2024", "2025"), multiple = TRUE)
      )
    )
  )
}

test_that("resetting the page group leaves global filters alone", {
  result <- group_panel()
  shiny::testServer(result$server, {
    session$userData$global_filter_rv <- shiny::reactiveValues(year = NULL)
    session$userData$nav_rv <- shiny::reactive("p")
    session$setInputs(year = "2024")

    session$setInputs(edit_filter = list(id = "board", action = "add"))
    session$setInputs(board = "A", year = "2025")

    expect_equal(session$userData[["p_filter_board"]]()$value, "A")
    expect_false(is.null(session$userData$global_filter_rv$year))

    session$setInputs(reset_group = "page")

    # The page group's own filter is back to its unadded default.
    expect_null(session$userData[["p_filter_board"]]())
    # The global group, not part of this reset, keeps its value.
    expect_false(is.null(session$userData$global_filter_rv$year))
  })
})

test_that("an unknown group key is ignored", {
  result <- group_panel()
  shiny::testServer(result$server, {
    session$userData$global_filter_rv <- shiny::reactiveValues(year = NULL)
    session$userData$nav_rv <- shiny::reactive("p")
    session$setInputs(board = character(0))

    session$setInputs(edit_filter = list(id = "board", action = "add"))
    session$setInputs(board = "A")
    expect_false(is.null(session$userData[["p_filter_board"]]()))

    expect_no_error(session$setInputs(reset_group = "nope"))
    expect_false(is.null(session$userData[["p_filter_board"]]()))
  })
})

test_that("batch mode: resetting one group leaves the other's staged value intact", {
  result <- group_panel(mode = "batch")
  shiny::testServer(result$server, {
    session$userData$global_filter_rv <- shiny::reactiveValues(year = NULL)
    session$userData$nav_rv <- shiny::reactive("p")
    sent <- list()
    session$sendCustomMessage <- function(type, message) {
      sent[[length(sent) + 1]] <<- list(type = type, message = message)
      invisible(NULL)
    }
    session$setInputs(year = "2024")

    session$setInputs(edit_filter = list(id = "board", action = "add"))
    session$setInputs(board = "A", year = "2025")
    session$setInputs(apply_filters = 1)

    # Applying committed both groups' current input into staged_rv.
    expect_false(is.null(session$userData[["p_filter_board"]]()))
    expect_false(is.null(session$userData[["global_filter_year"]]()))

    session$setInputs(reset_group = "page")

    # The page group's own filter is back to unstaged.
    expect_null(session$userData[["p_filter_board"]]())
    # The global group's staged value survives a page-only reset.
    expect_false(is.null(session$userData[["global_filter_year"]]()))

    # The global group's input still matches what was staged for it, so
    # a page-only reset must not mark it unsaved.
    apply_msgs <- Filter(function(m) identical(m$type, "phs_filter_apply"), sent)
    last_groups <- apply_msgs[[length(apply_msgs)]]$message$groups
    expect_false(isTRUE(last_groups[["p-group_global"]]))
  })
})

test_that("a component-scoped batch panel sends the unsaved message without a group", {
  # A component-scoped panel (a chart or table's own toolbar) has no
  # sidebar groups at all, so filter_batch_manager() is called with an
  # empty group_ids. The unsaved-indicator observer still needs to send
  # its message on every input change. It just reports no groups.
  #
  # shiny::testServer() does not record custom messages, and an error
  # inside a plain shiny::observe() is isolated to that observer rather
  # than raised to the caller of setInputs(), so a bug here would not
  # otherwise show up as a test failure. Standing in for
  # session$sendCustomMessage() on the test's own session instance
  # records what was actually sent.
  panel <- phs_control_panel(
    phs_filter_select("board", "Board", "Board", c("A", "B"), multiple = TRUE),
    mode = "batch"
  )
  result <- materialise(panel,
    ns = shiny::NS("p"),
    context = list(page_id = "p", scope = "component", component_id = "comp_x")
  )
  shiny::testServer(result$server, {
    sent <- list()
    session$sendCustomMessage <- function(type, message) {
      sent[[length(sent) + 1]] <<- list(type = type, message = message)
      invisible(NULL)
    }
    session$setInputs(board = "A")

    apply_msgs <- Filter(function(m) identical(m$type, "phs_filter_apply"), sent)
    expect_true(length(apply_msgs) > 0)
    expect_identical(apply_msgs[[length(apply_msgs)]]$message$groups, list())
  })
})

test_that("a group's optional filter menu carries the group's own class", {
  # The menu arrives inside Bootstrap's dropdown container, whose class
  # names a behaviour every dropdown on the page shares. The stylesheet
  # sets the space between the menu and the filters above it through
  # .phs-filter-group__edit, so that class has to reach the wrapper the
  # group renders.
  doc <- xml2::read_html(paste0(
    "<body>", as.character(htmltools::renderTags(group_panel()$ui)$html), "</body>"
  ))
  menu <- xml2::xml_find_first(
    doc, "//div[contains(concat(' ', @class, ' '), ' phs-filter-group__edit ')]"
  )
  expect_false(is.na(menu))
  expect_false(is.na(
    xml2::xml_find_first(menu, ".//button[@id='p-edit_filters_btn_page']")
  ))
})
