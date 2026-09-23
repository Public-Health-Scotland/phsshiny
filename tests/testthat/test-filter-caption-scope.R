# A reader has to know which control to change, so the "Filtered by"
# caption names the scope of every filter: all pages, this page, or this
# component alone.

desc_map <- list(
  year = list(id = "year", label = "Year"),
  board = list(id = "board", label = "Board"),
  sex = list(id = "sex", label = "Sex")
)
outcomes <- list(
  list(id = "year", scope = "global", outcome = "applied",
    spec = list(operator = "%in%", value = 2025)),
  list(id = "board", scope = "page", outcome = "applied",
    spec = list(operator = "%in%", value = "NHS Lothian")),
  list(id = "sex", scope = "component", outcome = "skipped",
    spec = NULL, reason = "column absent")
)

test_that("scope labels name the component and merge a single page", {
  labels <- caption_scope_labels(content_page_count = 3L, component_noun = "chart")
  expect_identical(unname(labels[c("global", "page", "component")]),
    c("All pages", "This page", "This chart"))
  single <- caption_scope_labels(content_page_count = 1L, component_noun = "table")
  expect_identical(unname(single[["global"]]), "This page")
})

test_that("outcomes group by scope in the order they apply", {
  groups <- caption_scope_groups(outcomes, desc_map,
    caption_scope_labels(3L, "chart"))
  expect_identical(vapply(groups, `[[`, "", "label"),
    c("All pages", "This page", "This chart"))
  expect_identical(groups[[1]]$active, "Year = 2025")
  expect_identical(groups[[2]]$active, "Board = NHS Lothian")
  expect_match(groups[[3]]$not_applied, "Sex not applied")
})

test_that("a single-page app shows one group for global and page filters", {
  groups <- caption_scope_groups(outcomes, desc_map,
    caption_scope_labels(1L, "chart"))
  expect_identical(groups[[1]]$label, "This page")
  expect_identical(groups[[1]]$active, c("Year = 2025", "Board = NHS Lothian"))
})

test_that("scope text reads as one sentence per scope", {
  groups <- caption_scope_groups(outcomes[1:2], desc_map,
    caption_scope_labels(3L, "chart"))
  expect_identical(caption_scope_text(groups),
    "All pages: Year = 2025. This page: Board = NHS Lothian.")
})

test_that("apply_filter_set records the scope of each filter", {
  session <- shiny::MockShinySession$new()
  session$userData[["p_filter_board"]] <- function() {
    list(column = "board", operator = "%in%", value = "A")
  }
  record_filter_key(session, "p_filter_board", "board",
    list(page_id = "p", scope = "page", filter_prefix = "p_filter_"))
  res <- apply_filter_set(data.frame(board = c("A", "B")), session,
    c(board = "p_filter_board"))
  expect_identical(res$outcomes[[1]]$scope, "page")
})

test_that("a component narrowed only by its own panel shows a caption", {
  table <- phs_table(data.frame(board = c("A", "B")),
    filters = NULL,
    controls = phs_control_panel(
      phs_filter_select("board", "board", "Board", c("A", "B"), multiple = TRUE)
    )
  )
  result <- materialise(table, ns = shiny::NS("p"), context = list(page_id = "p"))
  # generate_content_id() folds the page index into the bare id, so the
  # first table on the first page is "pg1-table1" rather than "table1".
  shiny::testServer(result$server, {
    session$setInputs(`pg1-table1-board` = "A")
    session$flushReact()
    caption <- output[["pg1-table1_caption"]]
    expect_match(caption$html, "This table", fixed = TRUE)
    expect_match(caption$html, "Board = A", fixed = TRUE)
  })
})

test_that("a KPI card narrowed only by its own panel shows a caption", {
  # The same rule holds for a KPI card as for a table or chart: a card
  # opting out of page filters can still be narrowed by its own control
  # panel, and the caption's accessible name and tooltip must say so.
  kpi <- phs_kpi(
    data.frame(board = c("A", "B"), n = c(1, 2)),
    column = "n", calc = "sum", title = "Admissions",
    filters = NULL,
    controls = phs_control_panel(
      phs_filter_select("board", "board", "Board", c("A", "B"), multiple = TRUE)
    )
  )
  result <- materialise(kpi, ns = shiny::NS("p"), context = list(page_id = "p"))
  # generate_content_id() folds the page index into the bare id, so the
  # first KPI on the first page is "pg1-kpi1" rather than "kpi1".
  shiny::testServer(result$server, {
    session$setInputs(`pg1-kpi1-board` = "A")
    session$flushReact()
    caption <- output[["pg1-kpi1_caption"]]
    expect_match(caption$html, "This card", fixed = TRUE)
    expect_match(caption$html, "Board = A", fixed = TRUE)
  })
})
