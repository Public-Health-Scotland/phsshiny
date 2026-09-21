# The three routes into the data pipeline, each walked from the first thing
# its author types to a running application. Every piece these routes use
# has tests of its own. These hold the pieces together, so a change that
# keeps each piece passing while breaking the path between them still fails
# here.

withr::defer(reset_process_data_store())

# The built app holds its page as a request handler rather than a tag, so a
# test that needs the markup asks the handler for the landing page.
journey_served_html <- function(app) {
  app$httpHandler(list(
    PATH_INFO = "/",
    REQUEST_METHOD = "GET",
    QUERY_STRING = "",
    HTTP_HOST = "localhost",
    SERVER_NAME = "localhost",
    SERVER_PORT = "1",
    rook.url_scheme = "http"
  ))$content
}

journey_admissions <- function() {
  data.frame(
    year = c(2021L, 2021L, 2022L, 2022L),
    hb_name = c("NHS A", "NHS B", "NHS A", "NHS B"),
    admissions = c(1050L, 1050L, 1102L, 1401L)
  )
}

# A draft leaves two questions for a person to answer. These are the answers
# the data-contracts article gives, applied the way that article applies
# them.
answer_draft <- function(path) {
  lines <- readLines(path)
  lines <- sub("^lowest_geography: ''$", "lowest_geography: S08", lines)
  lines <- sub(
    "^  status: ''$", "  status: applied\n  method: rounding to 5", lines
  )
  writeLines(lines, path)
}

finding_severities <- function(findings) {
  vapply(findings, function(f) f$severity, character(1))
}

board_filter <- function() {
  phs_filter_select(
    column = "hb_name", label = "Health board",
    choices = c("NHS A", "NHS B"), multiple = TRUE
  )
}

test_that("a new application runs from a drafted contract to a filtered page", {
  reset_process_data_store()
  withr::local_dir(withr::local_tempdir())
  dir.create("data")
  admissions <- journey_admissions()

  # The pipeline drafts a contract, a person answers what the data cannot,
  # and the pipeline checks its output before publishing both files.
  draft_data_contract(admissions, "data/admissions.contract.yml")
  expect_error(
    read_data_contract("data/admissions.contract.yml"), "lowest_geography"
  )
  answer_draft("data/admissions.contract.yml")
  contract <- read_data_contract("data/admissions.contract.yml")
  expect_length(check_data_contract(admissions, contract), 0L)
  saveRDS(admissions, "data/admissions.rds")
  phs_create_data_release(
    date = "2026-09-01", period_covered = "2021 to 2022",
    sources = "Admissions"
  )

  # The application declares the dataset once. The contract beside the file
  # is found without being named.
  adm <- phs_data("Admissions", "data/admissions.rds")
  app <- phs_publication(
    title = "Admissions in Scotland",
    global_controls = list(board_filter()),
    home_page = phs_home_page(phs_text("Welcome")),
    pages = list(phs_page(
      "Admissions",
      phs_section(
        "By board",
        phs_kpi(adm, column = "admissions", calc = "sum", title = "Admissions"),
        phs_table(adm)
      )
    )),
    metadata = list(
      description = "Admissions by board.",
      contact = list(email = "phs.team@phs.scot")
    )
  )

  # The deployment gate passes, and has nothing to warn about because the
  # one dataset carries its contract.
  findings <- phs_check_app(app, read_data = TRUE, stop_on = "error")
  expect_false(any(finding_severities(findings) %in% c("error", "warning")))

  # Before any rows are read, the reader is served the table's shape from
  # the contract and the release the pipeline recorded.
  html <- journey_served_html(app)
  columns <- xml2::xml_text(xml2::xml_find_all(
    xml2::read_html(html),
    paste0(
      "//*[starts-with(@data-phs-skeleton-for, 'admissions-')]",
      "//*[contains(@class, 'phs-skeleton-col')]"
    )
  ))
  expect_equal(columns, c("year", "hb_name", "admissions"))
  expect_match(html, "2021 to 2022", fixed = TRUE)

  # A reader picks a board, and the declared data narrows to it.
  shiny::testServer(app, {
    session$setInputs(`phs-nav` = "admissions")
    session$setInputs(`admissions-health_board` = "NHS A")
    rows <- shiny::isolate(phs_get_data(adm, session, page_id = "admissions")())
    expect_equal(unique(rows$hb_name), "NHS A")
  })
})

test_that("an application over linked datasets reads each once and discloses a missed filter", {
  reset_process_data_store()
  admissions <- journey_admissions()
  beds_reads <- 0L
  beds <- data.frame(year = c(2021L, 2022L), hb_name = "NHS A", beds = c(10L, 12L))
  population <- data.frame(year = c(2021L, 2022L), people = c(5.0e6, 5.1e6))

  # A rate combines two products, so the pipeline builds it as a product of
  # its own and the application declares it like any other.
  rate <- merge(
    stats::aggregate(admissions ~ year, admissions, sum), population
  )
  rate$per_100k <- rate$admissions / rate$people * 1e5

  adm <- phs_data("Admissions", admissions)
  bed <- phs_data("Beds", function() {
    beds_reads <<- beds_reads + 1L
    beds
  })
  pop <- phs_data("Population", population, role = "reference")
  rat <- phs_data("Admission rate", rate[c("year", "per_100k")], role = "derived")

  app <- phs_data_explorer(
    title = "Activity",
    global_controls = list(board_filter()),
    pages = list(
      phs_page("Activity", phs_section(
        "By board",
        phs_table(adm), phs_table(bed), phs_table(pop)
      )),
      phs_page("Rates", phs_section(
        "Rate",
        phs_table(rat),
        phs_chart(bed, function(data) plot(data$beds), alt_text = "Beds by year")
      ))
    )
  )

  # Four datasets held by five components, every one of them declared.
  info <- attr(app, "phs_app_info")
  expect_setequal(
    names(info$data), c("admissions", "beds", "population", "admission_rate")
  )
  expect_equal(info$summary$datasets, 4L)
  expect_equal(info$summary$declared, 5L)
  expect_equal(info$summary$undeclared, 0L)

  shiny::testServer(app, {
    session$setInputs(`phs-nav` = "activity")
    session$setInputs(`activity-health_board` = "NHS A")

    outcome_of <- function(declaration) {
      bundle <- make_filtered_bundle(
        declaration, "all", list(page_id = "activity")
      )(session)
      vapply(shiny::isolate(bundle())$outcomes, `[[`, character(1), "outcome")
    }
    # One page filter reaches the two datasets with a board column and
    # passes over the one without, which is correct rather than a fault.
    expect_equal(outcome_of(adm), "applied")
    expect_equal(outcome_of(bed), "applied")
    expect_equal(outcome_of(pop), "skipped")

    # The card for the dataset the filter passed over says so, because a
    # reader would otherwise take its figures as narrowed to the board.
    caption <- session$getOutput("activity-pg1-sec1-table3_caption")$html
    expect_match(caption, "Health board not applied", fixed = TRUE)

    # Beds is held on two pages and read from its origin once.
    shiny::isolate(phs_get_data(bed, session, page_id = "rates")())
    expect_equal(beds_reads, 1L)
  })
})

test_that("an application migrating from custom code becomes visible a step at a time", {
  reset_process_data_store()
  withr::local_dir(withr::local_tempdir())
  admissions <- journey_admissions()
  received <- NULL

  custom_app <- function(data) {
    phs_app(
      title = "Migrating",
      home_page = phs_home_page(phs_section("Trend", phs_custom(
        ui = htmltools::div(),
        data = data,
        server = function(input, output, session) {
          rows <- if (is.null(data)) {
            function() admissions
          } else {
            phs_get_data(data, session)
          }
          received <<- shiny::isolate(
            stats::aggregate(admissions ~ year, rows(), sum)
          )
        }
      )))
    )
  }

  # A wholly custom application passes data to no component, so the gate
  # can describe nothing about it. That is where a migration starts.
  undeclared <- custom_app(NULL)
  start <- attr(undeclared, "phs_app_info")$summary
  expect_equal(start$datasets, 0L)
  expect_equal(start$custom, 1L)
  expect_false(any(
    finding_severities(phs_check_app(undeclared)) %in% c("error", "warning")
  ))

  # Handing the same custom component a declaration makes the dataset
  # visible to the gate, which then asks for its contract.
  adm <- phs_data("Admissions", admissions)
  declared <- custom_app(adm)
  warnings <- Filter(
    function(f) identical(f$severity, "warning"), phs_check_app(declared)
  )
  expect_length(warnings, 1L)
  expect_match(warnings[[1]]$message, "Admissions", fixed = TRUE)
  shiny::testServer(declared, NULL)
  expect_equal(nrow(received), 2L)

  # Drafting a contract from the source and again from what the component
  # received shows the reshaping the component does, which is the work to
  # move into the pipeline.
  draft_data_contract(admissions, "source.contract.yml", name = "admissions")
  draft_data_contract(received, "received.contract.yml", name = "admissions")
  answer_draft("source.contract.yml")
  answer_draft("received.contract.yml")
  changes <- compare_data_contracts(
    read_data_contract("source.contract.yml"),
    read_data_contract("received.contract.yml")
  )
  kinds <- vapply(changes, `[[`, character(1), "change")
  expect_true("column_removed" %in% kinds)
  expect_true("grain_changed" %in% kinds)

  # With the reshaping moved upstream, the pipeline publishes the summary and
  # an ordinary component holds it. Nothing is left the gate cannot see.
  by_year <- phs_data("Admissions by year", received)
  migrated <- phs_app(
    title = "Migrated",
    home_page = phs_home_page(phs_section("Trend", phs_table(by_year)))
  )
  summary <- attr(migrated, "phs_app_info")$summary
  expect_equal(summary$custom, 0L)
  expect_equal(summary$datasets, 1L)
  expect_equal(summary$declared, 1L)
})

test_that("an application declaring nothing builds, runs and shares its data", {
  reset_process_data_store()
  admissions <- journey_admissions()
  app <- phs_app(
    title = "Undeclared",
    home_page = phs_home_page(phs_section(
      "Admissions",
      phs_kpi(admissions, column = "admissions", calc = "sum", title = "Total"),
      phs_table(admissions)
    ))
  )
  summary <- attr(app, "phs_app_info")$summary
  expect_equal(summary$datasets, 0L)
  expect_equal(summary$undeclared, 2L)
  shiny::testServer(app, {
    first <- make_filtered_bundle(admissions, "all", list(page_id = "home"))(session)
    second <- make_filtered_bundle(admissions, "all", list(page_id = "home"))(session)
    expect_identical(first, second)
  })
})

test_that("a dataset moved from a file to a pin changes only its declaration", {
  skip_if_not_installed("pins")
  reset_process_data_store()
  withr::local_dir(withr::local_tempdir())
  admissions <- journey_admissions()
  saveRDS(admissions, "admissions.rds")
  board <- pins::board_folder("board")
  suppressMessages(pins::pin_write(board, admissions, "admissions", type = "rds"))

  build <- function(declaration) {
    phs_app(
      title = "Moving",
      home_page = phs_home_page(phs_section("S", phs_table(declaration)))
    )
  }
  from_file <- build(phs_data("Admissions", "admissions.rds"))
  from_pin <- build(phs_data("Admissions", phs_pin_source(board, "admissions")))

  file_info <- attr(from_file, "phs_app_info")
  pin_info <- attr(from_pin, "phs_app_info")
  expect_identical(file_info$summary, pin_info$summary)
  expect_identical(names(file_info$data), names(pin_info$data))
  expect_identical(
    read_declared_data(file_info$data[[1]]),
    read_declared_data(pin_info$data[[1]])
  )
  expect_identical(
    phs_check_app(from_file, read_data = TRUE),
    phs_check_app(from_pin, read_data = TRUE)
  )
})
