# The prepare step writes the file the reader asked for, and only after it
# replies does the browser fetch it, so a setting can never arrive after the
# download request it belongs to.

make_entry <- function(kind = "table", allow_all_rows = FALSE, engine = NULL) {
  shown <- data.frame(year = 2024:2025, n = c(1, 2))
  all <- data.frame(year = 2019:2025, n = 1:7)
  entry <- new.env()
  entry$kind <- kind
  entry$engine <- engine
  entry$allow_all_rows <- allow_all_rows
  entry$get_data <- function() shown
  entry$get_all_data <- function() all
  entry$render_func <- function(d) plot(d$year, d$n)
  entry$about <- function(rows) {
    export_about("Cases", NULL, list(source = "SMR01"), character(0), rows)
  }
  entry$set_ctx <- function() NULL
  entry$prepared <- NULL
  entry
}

test_that("a data request writes the file and replies with a preview", {
  session <- shiny::MockShinySession$new()
  register_export(session, "page-table1", make_entry())

  reply <- prepare_export(list(
    request_id = 3, component = "page-table1",
    settings = list(what = "data", format = "csv", filename = "Cases_20260922")
  ), session)

  expect_true(reply$ok)
  expect_identical(reply$request_id, 3)
  expect_identical(reply$filename, "Cases_20260922.csv")
  expect_identical(reply$rows, 2L)
  expect_identical(reply$preview$columns, c("year", "n"))
  expect_length(reply$preview$rows, 2L)

  entry <- session$userData$.phs_export_registry[["page-table1"]]
  expect_true(file.exists(entry$prepared$path))
  expect_identical(utils::read.csv(entry$prepared$path)$year, 2024:2025)
})

test_that("all rows reads the data before filtering when allowed", {
  session <- shiny::MockShinySession$new()
  register_export(session, "page-table1", make_entry(allow_all_rows = TRUE))
  reply <- prepare_export(list(
    request_id = 1, component = "page-table1",
    settings = list(what = "data", format = "csv", rows = "all")
  ), session)
  expect_identical(reply$rows, 7L)
  expect_identical(reply$row_counts, list(shown = 2L, all = 7L))
})

test_that("a refused request replies with the reason and writes nothing", {
  session <- shiny::MockShinySession$new()
  register_export(session, "page-table1", make_entry())
  reply <- prepare_export(list(
    request_id = 1, component = "page-table1",
    settings = list(what = "data", format = "csv", rows = "all")
  ), session)
  expect_false(reply$ok)
  expect_match(reply$message, "All rows")
  expect_null(session$userData$.phs_export_registry[["page-table1"]]$prepared)
})

test_that("an unknown component is refused", {
  session <- shiny::MockShinySession$new()
  reply <- prepare_export(
    list(request_id = 1, component = "nope", settings = list()),
    session
  )
  expect_false(reply$ok)
  expect_match(reply$message, "no longer available")
})

test_that("a static chart image is written at the requested size", {
  session <- shiny::MockShinySession$new()
  register_export(session, "page-chart1", make_entry(kind = "chart", engine = "plot"))
  reply <- prepare_export(list(
    request_id = 1, component = "page-chart1",
    settings = list(what = "image", format = "png", width = 640, height = 400, annotate = TRUE)
  ), session)
  expect_true(reply$ok)
  path <- session$userData$.phs_export_registry[["page-chart1"]]$prepared$path
  expect_identical(dim(png::readPNG(path))[1:2], c(400L, 640L))
})

test_that("a plotly image request is refused because the browser writes it", {
  session <- shiny::MockShinySession$new()
  register_export(session, "page-chart1", make_entry(kind = "chart", engine = "plotly"))
  reply <- prepare_export(list(
    request_id = 1, component = "page-chart1",
    settings = list(what = "image", format = "png", width = 640, height = 400)
  ), session)
  expect_false(reply$ok)
})

test_that("a drawing error becomes a plain message", {
  session <- shiny::MockShinySession$new()
  entry <- make_entry(kind = "chart", engine = "plot")
  entry$render_func <- function(d) stop("bad")
  register_export(session, "page-chart1", entry)
  reply <- prepare_export(list(
    request_id = 1, component = "page-chart1",
    settings = list(what = "image", format = "png", width = 640, height = 400)
  ), session)
  expect_false(reply$ok)
  expect_identical(reply$message, "The chart could not be drawn at this size.")
})

test_that("empty data is reported so Save can be disabled", {
  session <- shiny::MockShinySession$new()
  entry <- make_entry()
  entry$get_data <- function() data.frame(year = integer(0))
  register_export(session, "page-table1", entry)
  reply <- prepare_export(list(
    request_id = 1, component = "page-table1",
    settings = list(what = "data", format = "csv")
  ), session)
  expect_true(reply$ok)
  expect_identical(reply$rows, 0L)
})

test_that("prepared files live in one folder per session", {
  session <- shiny::MockShinySession$new()
  dir1 <- export_session_dir(session)
  expect_identical(export_session_dir(session), dir1)
  expect_true(dir.exists(dir1))
})

# The tests above build a registry entry by hand. These two drive the real
# path instead. A materialised table or chart runs through its own server
# function and registers itself, and the file its download link would serve
# is the one prepare_export() writes.

test_that("a materialised table registers itself and can be prepared", {
  tbl <- phs_table(
    data.frame(year = 2024:2025, n = 1:2),
    caption = "Cases", download = TRUE
  )
  result <- materialise(tbl,
    ns = shiny::NS("p"),
    context = list(
      page_index = 1, section_index = 1, item_index = 1, page_id = "p"
    )
  )

  shiny::testServer(result$server, {
    component_id <- session$ns("pg1-sec1-table1")
    entry <- session$userData$.phs_export_registry[[component_id]]
    expect_false(is.null(entry))

    # The download handler is wired to this component's entry. Fetching it
    # before anything has been prepared reaches our own refusal rather than
    # Shiny's "no such output" error, which proves the handler is registered
    # under this id and reads from this entry.
    expect_error(
      output[["pg1-sec1-table1_export"]],
      "No file has been prepared"
    )

    reply <- prepare_export(list(
      request_id = 1, component = component_id,
      settings = list(what = "data", format = "csv")
    ), session)
    expect_true(reply$ok)
    expect_identical(reply$rows, 2L)

    # Now that a file is prepared, the same handler serves it without error.
    expect_no_error(output[["pg1-sec1-table1_export"]])
  })
})

test_that("a materialised chart registers itself and can be prepared", {
  chart <- phs_chart(
    data = data.frame(year = 2024:2025, n = 1:2),
    render_func = function(d) plot(d$year, d$n),
    engine = "plot", alt_text = "Cases by year", download = TRUE
  )
  result <- materialise(chart,
    ns = shiny::NS("p"),
    context = list(
      page_index = 1, section_index = 1, item_index = 1, page_id = "p"
    )
  )

  shiny::testServer(result$server, {
    component_id <- session$ns("pg1-sec1-chart1")
    entry <- session$userData$.phs_export_registry[[component_id]]
    expect_false(is.null(entry))
    expect_error(
      output[["pg1-sec1-chart1_export"]],
      "No file has been prepared"
    )

    reply <- prepare_export(list(
      request_id = 1, component = component_id,
      settings = list(what = "image", format = "png", width = 640, height = 400)
    ), session)
    expect_true(reply$ok)

    expect_no_error(output[["pg1-sec1-chart1_export"]])
  })
})
