# phs_get_data() must resolve its page context at call time, immediately
# before the reactive is constructed - not on every reactive fire. The
# materialise.phs_custom() wrapper writes this component's page id into
# session$userData[["phs_page_id"]] right before running the user's
# server body, so a call-time read is guaranteed to see the right page
# even if a different page's id was ambient a moment earlier. Resolving
# on every fire instead would be vulnerable to built-in components on
# other pages rewriting the ambient id between fires.

test_that("phs_get_data resolves to the component's own page, not a stale ambient one", {
  df <- data.frame(Board = c("A", "B", "A"), Value = 1:3)

  # Page 1's filter keeps only Board == "A". Page 2 declares no filters.
  filter_session <- list(userData = new.env(parent = emptyenv()))
  filter_session$userData$page1_filter_board <- function() {
    list(id = "board", column = "Board", operator = "==", value = "A")
  }
  phsshiny:::record_filter_key(filter_session, "page1_filter_board", "board",
                               list(page_id = "page1"))

  ud <- filter_session$userData
  session <- list(userData = ud)

  # Ambient page id is page 1 immediately before the custom component's
  # server runs (e.g. left over from a built-in component on page 1).
  ud[["phs_page_id"]] <- "page1"

  captured <- new.env(parent = emptyenv())
  custom <- phs_custom(
    ui = htmltools::tags$div(),
    server = function(input, output, session) {
      captured$get_data <- phs_get_data(df, session)
    }
  )

  # This component is materialised on page 2 - the wrapper must overwrite
  # the ambient page id with "page2" before the server body above runs.
  result <- phsshiny:::materialise(custom, context = list(page_id = "page2"))
  result$server(NULL, NULL, session)

  # If phs_get_data() had resolved against the stale "page1" ambient value,
  # page 1's filter would apply and only 2 rows would survive. It must
  # instead see page 2 (no filters) and return all 3 rows.
  page2_result <- shiny::isolate(captured$get_data())
  expect_equal(nrow(page2_result), 3)
})

test_that("phs_get_data honours an explicit page_id over the ambient one", {
  df <- data.frame(Board = c("A", "B", "A"), Value = 1:3)

  ud <- new.env(parent = emptyenv())
  session <- list(userData = ud)

  ud$page1_filter_board <- function() {
    list(id = "board", column = "Board", operator = "==", value = "A")
  }
  phsshiny:::record_filter_key(session, "page1_filter_board", "board",
                               list(page_id = "page1"))

  ud[["phs_page_id"]] <- "page2"
  get_data <- phs_get_data(df, session, page_id = "page1")

  result <- shiny::isolate(get_data())
  expect_equal(nrow(result), 2)
})

test_that("materialise.phs_custom writes its own page id before the server runs", {
  seen <- new.env(parent = emptyenv())

  custom <- phs_custom(
    ui = htmltools::tags$div(),
    server = function(input, output, session) {
      seen$page_id <- session$userData[["phs_page_id"]]
    }
  )

  result <- phsshiny:::materialise(custom, context = list(page_id = "page2"))

  ud <- new.env(parent = emptyenv())
  ud[["phs_page_id"]] <- "page1"
  session <- list(userData = ud)

  result$server(NULL, NULL, session)

  expect_equal(seen$page_id, "page2")
})
