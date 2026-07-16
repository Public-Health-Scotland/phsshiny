# test-materialise.R
# Tests for the materialisation system

# ==============================================================================
# materialise generic
# ==============================================================================

test_that("materialise.default errors for unknown classes", {
  bad_obj <- structure(list(), class = "phs_unknown")
  expect_error(
    materialise(bad_obj),
    "Cannot materialise"
  )
})

test_that("materialise.default includes class name in error", {
  bad_obj <- structure(list(), class = c("foo", "bar"))
  expect_error(
    materialise(bad_obj),
    "foo/bar"
  )
})


# ==============================================================================
# detect_trend_direction (helper)
# ==============================================================================

test_that("detect_trend_direction detects positive trends", {
  expect_equal(detect_trend_direction("+2.1%"), "up")
  expect_equal(detect_trend_direction("+100"), "up")
  expect_equal(detect_trend_direction("5%"), "up")
})

test_that("detect_trend_direction detects negative trends", {
  expect_equal(detect_trend_direction("-0.5%"), "down")
  expect_equal(detect_trend_direction("-3"), "down")
})

test_that("detect_trend_direction detects neutral", {
  expect_equal(detect_trend_direction("0%"), "neutral")
  expect_equal(detect_trend_direction("no change"), "neutral")
  expect_equal(detect_trend_direction(NULL), "neutral")
  expect_equal(detect_trend_direction(""), "neutral")
})

test_that("detect_trend_direction is defensive against malformed input", {
  # protection from character(0) crashing with `argument is of length zero`
  # via the `if (!nzchar(x))` branch- should return "neutral" silently.
  expect_equal(detect_trend_direction(character(0)), "neutral")
  expect_equal(detect_trend_direction(NA_character_), "neutral")
  expect_equal(detect_trend_direction(c("+5", "-3")), "neutral")
  expect_equal(detect_trend_direction(42L), "neutral") # non-character
})


# ==============================================================================
# compose_servers
# ==============================================================================

test_that("compose_servers returns NULL for no servers", {
  results <- list(
    list(ui = "a", server = NULL),
    list(ui = "b", server = NULL)
  )
  expect_null(compose_servers(results))
})

test_that("compose_servers returns function for one server", {
  called <- FALSE
  fn <- function(input, output, session) {
    called <<- TRUE
  }
  results <- list(
    list(ui = "a", server = fn),
    list(ui = "b", server = NULL)
  )
  composed <- compose_servers(results)
  expect_true(is.function(composed))
})

test_that("compose_servers calls all server functions", {
  calls <- character(0)
  fn1 <- function(input, output, session) {
    calls <<- c(calls, "fn1")
  }
  fn2 <- function(input, output, session) {
    calls <<- c(calls, "fn2")
  }
  results <- list(
    list(ui = "a", server = fn1),
    list(ui = "b", server = fn2)
  )
  composed <- compose_servers(results)
  composed(NULL, NULL, NULL)
  expect_equal(calls, c("fn1", "fn2"))
})


# ==============================================================================
# materialise.phs_kpi
# ==============================================================================

test_that("materialise.phs_kpi returns list with ui and server", {
  kpi <- phs_kpi("Cases", 1234)
  result <- materialise(kpi)
  expect_type(result, "list")
  expect_true("ui" %in% names(result))
  expect_true("server" %in% names(result))
  expect_null(result$server)
})

test_that("materialise.phs_kpi produces flat KPI card output", {
  kpi <- phs_kpi("Cases", 1234)
  result <- materialise(kpi)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("Cases", html))
  expect_true(grepl("1234", html))
  expect_true(grepl("phs-kpi-card", html))
  expect_true(grepl("phs-kpi-label", html))
  expect_true(grepl("phs-kpi-value", html))
})

test_that("materialise.phs_kpi includes trend badge", {
  kpi <- phs_kpi("Cases", 100, trend = "+5%")
  result <- materialise(kpi)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("phs-trend-badge", html))
  expect_true(grepl("\\+5%", html))
})

test_that("materialise.phs_kpi uses explicit trend direction", {
  kpi <- phs_kpi("Cases", 100, trend = "+5%", trend_direction = "down")
  result <- materialise(kpi)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("phs-trend-negative", html))
})

test_that("materialise.phs_kpi auto-detects trend direction", {
  kpi_up <- phs_kpi("A", 1, trend = "+5%")
  kpi_down <- phs_kpi("B", 2, trend = "-3%")
  result_up <- materialise(kpi_up)
  result_down <- materialise(kpi_down)
  html_up <- htmltools::renderTags(result_up$ui)$html
  html_down <- htmltools::renderTags(result_down$ui)$html
  expect_true(grepl("phs-trend-positive", html_up))
  expect_true(grepl("phs-trend-negative", html_down))
})

test_that("materialise.phs_kpi without trend has no badge", {
  kpi <- phs_kpi("Cases", 100)
  result <- materialise(kpi)
  html <- htmltools::renderTags(result$ui)$html
  expect_false(grepl("phs-trend-badge", html))
})

test_that("materialise.phs_kpi includes subtitle", {
  kpi <- phs_kpi("Rate", 520, subtitle = "per 100,000")
  result <- materialise(kpi)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("per 100,000", html))
  expect_true(grepl("phs-kpi-subtitle", html))
})

test_that("materialise.phs_kpi has aria-label for accessibility", {
  kpi <- phs_kpi("Cases", 42)
  result <- materialise(kpi)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("aria-label", html))
  expect_true(grepl("KPI: Cases", html))
})

test_that("materialise.phs_kpi renders without error when icon provided", {
  kpi <- phs_kpi("Cases", 100, icon = "activity")
  result <- materialise(kpi)
  html <- htmltools::renderTags(result$ui)$html
  # Flat design: icon is accepted by constructor but not rendered visually
  expect_true(grepl("phs-kpi-card", html))
  expect_true(grepl("Cases", html))
})


# ==============================================================================
# materialise.phs_table
# ==============================================================================

test_that("materialise.phs_table returns list with ui and server", {
  tbl <- phs_table(data.frame(x = 1:3))
  result <- materialise(tbl)
  expect_type(result, "list")
  expect_true("ui" %in% names(result))
  expect_true("server" %in% names(result))
  expect_true(is.function(result$server))
})

test_that("materialise.phs_table produces DTOutput", {
  tbl <- phs_table(data.frame(x = 1:3), caption = "My Table")
  result <- materialise(tbl)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("datatables", html) || grepl("shiny-html-output", html))
  expect_true(grepl("My Table", html))
})

test_that("materialise.phs_table uses context for ID", {
  tbl <- phs_table(data.frame(x = 1))
  ctx <- list(page_index = 2, section_index = 3, item_index = 1)
  result <- materialise(tbl, context = ctx)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("pg2-sec3-table1", html))
})

test_that("materialise.phs_table without caption has no header", {
  tbl <- phs_table(data.frame(x = 1))
  result <- materialise(tbl)
  html <- htmltools::renderTags(result$ui)$html
  # Card should still render but without a header text
  expect_true(grepl("card", html, ignore.case = TRUE))
})


# ==============================================================================
# materialise.phs_chart
# ==============================================================================

test_that("materialise.phs_chart returns list with ui and server", {
  chart <- phs_chart(function() plot(1:10))
  result <- materialise(chart)
  expect_type(result, "list")
  expect_true("ui" %in% names(result))
  expect_true("server" %in% names(result))
  expect_true(is.function(result$server))
})

test_that("materialise.phs_chart produces plotOutput", {
  chart <- phs_chart(function() plot(1:10), title = "My Chart")
  result <- materialise(chart)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("shiny-plot-output", html))
  expect_true(grepl("My Chart", html))
})

test_that("materialise.phs_chart uses custom height", {
  chart <- phs_chart(function() NULL, height = "600px")
  result <- materialise(chart)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("600px", html))
})

test_that("materialise.phs_chart uses context for ID", {
  chart <- phs_chart(function() NULL)
  ctx <- list(page_index = 1, section_index = 2, item_index = 3)
  result <- materialise(chart, context = ctx)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("pg1-sec2-chart3", html))
})

test_that("phs_chart with data tab creates navset_card_tab", {
  chart <- phs_chart(
    function() plot(1:10),
    title = "Test Chart",
    data = data.frame(x = 1:10),
    show_data_tab = TRUE
  )

  result <- materialise(chart)
  html <- htmltools::renderTags(result$ui)$html

  # Should have nav tabs structure
  expect_true(grepl("nav", html, ignore.case = TRUE))
  expect_true(grepl("Chart", html))
  expect_true(grepl("Data", html))
})

test_that("phs_chart without data tab creates standard card", {
  chart <- phs_chart(
    function() plot(1:10),
    title = "Test Chart"
  )

  result <- materialise(chart)
  html <- htmltools::renderTags(result$ui)$html

  # Should have standard card structure
  expect_true(grepl("card", html, ignore.case = TRUE))
  expect_true(grepl("Test Chart", html))
})

test_that("phs_chart data tab renders DT output", {
  chart <- phs_chart(
    function() plot(1:10),
    data = data.frame(x = 1:10, y = 2:11),
    show_data_tab = TRUE
  )

  result <- materialise(chart, context = list(
    page_index = 1, section_index = 1, item_index = 1
  ))

  html <- htmltools::renderTags(result$ui)$html
  # Should include DT output with _data suffix
  expect_true(grepl("pg1-sec1-chart1_data", html))
})


# ==============================================================================
# materialise.phs_text
# ==============================================================================

test_that("materialise.phs_text renders inline markdown", {
  txt <- phs_text("This is **bold** text.")
  result <- materialise(txt)
  expect_null(result$server)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("<strong>bold</strong>", html))
  expect_true(grepl("phs-text-block", html))
})

test_that("materialise.phs_text renders file markdown", {
  tmp <- tempfile(fileext = ".md")
  writeLines("# Hello\n\nWorld", tmp)
  on.exit(unlink(tmp))

  txt <- phs_text(tmp)
  result <- materialise(txt)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("Hello", html))
  expect_true(grepl("World", html))
})

test_that("materialise.phs_text warns for missing file", {
  txt <- phs_text("nonexistent_file.md")
  expect_warning(
    result <- materialise(txt),
    "not found"
  )
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("File not found", html))
})


# ==============================================================================
# materialise.phs_custom
# ==============================================================================

test_that("materialise.phs_custom passes through raw UI", {
  custom <- phs_custom(
    ui = htmltools::tags$div(id = "custom-test", "Hello")
  )
  result <- materialise(custom)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("custom-test", html))
  expect_null(result$server)
})

test_that("materialise.phs_custom passes through server", {
  called <- FALSE
  fn <- function(input, output, session) {
    called <<- TRUE
  }
  custom <- phs_custom(
    ui = htmltools::tags$div("Hi"),
    server = fn
  )
  result <- materialise(custom)
  expect_true(is.function(result$server))
  result$server(NULL, NULL, NULL)
  expect_true(called)
})

test_that("materialise.phs_custom handles function UI", {
  custom <- phs_custom(
    ui = function(ns) htmltools::tags$div(id = ns("test"), "Hello")
  )
  result <- materialise(custom, ns = shiny::NS("mymod"))
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("mymod-test", html))
})


# ==============================================================================
# materialise.phs_section
# ==============================================================================

test_that("materialise.phs_section renders heading", {
  section <- phs_section("Key Findings", phs_text("Hello"))
  result <- materialise(section)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("phs-section", html))
  expect_true(grepl("phs-section-heading", html))
  expect_true(grepl("Key Findings", html))
})

test_that("materialise.phs_section materialises children", {
  section <- phs_section(
    "KPIs",
    phs_kpi("A", 100),
    phs_kpi("B", 200)
  )
  result <- materialise(section)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("100", html))
  expect_true(grepl("200", html))
})

test_that("materialise.phs_section composes child servers", {
  calls <- character(0)
  section <- phs_section(
    "Data",
    phs_table(data.frame(x = 1)),
    phs_table(data.frame(y = 2))
  )
  result <- materialise(section)
  expect_true(is.function(result$server))
})

test_that("materialise.phs_section returns NULL server if no children need it", {
  section <- phs_section(
    "Text",
    phs_text("Hello"),
    phs_kpi("A", 1)
  )
  result <- materialise(section)
  expect_null(result$server)
})

test_that("materialise.phs_section renders description when provided", {
  section <- phs_section("Key Findings",
    phs_text("Hello"),
    description = "Summary of key metrics"
  )
  result <- materialise(section)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("phs-section-description", html))
  expect_true(grepl("Summary of key metrics", html))
})

test_that("materialise.phs_section has no description by default", {
  section <- phs_section("Key Findings", phs_text("Hello"))
  result <- materialise(section)
  html <- htmltools::renderTags(result$ui)$html
  expect_false(grepl("phs-section-description", html))
})

test_that("materialise.phs_section omits the decorative separator", {
  # The visual <hr class="phs-section-separator"> was removed -
  # section heading + spacing carry the visual separation.
  section <- phs_section("KPIs", phs_kpi("A", 1))
  result <- materialise(section)
  html <- htmltools::renderTags(result$ui)$html
  expect_false(grepl("phs-section-separator", html))
})

test_that("materialise.phs_section wraps KPI-only sections in strip", {
  section <- phs_section("KPIs",
    phs_kpi("A", 100),
    phs_kpi("B", 200),
    layout = "columns"
  )
  result <- materialise(section)
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("phs-kpi-strip", html))
})

test_that("materialise.phs_section does not wrap mixed content in strip", {
  section <- phs_section(
    "Mixed",
    phs_kpi("A", 100),
    phs_text("Some text")
  )
  result <- materialise(section)
  html <- htmltools::renderTags(result$ui)$html
  expect_false(grepl("phs-kpi-strip", html))
})


# ==============================================================================
# materialise.phs_topic
# ==============================================================================

test_that("materialise.phs_topic returns ui, server, and page_id", {
  topic <- phs_topic(
    "Vaccines",
    phs_page("MMR", phs_text("MMR info")),
    phs_page("Flu", phs_text("Flu info"))
  )

  result <- materialise(topic, context = list(page_index = 1L))
  expect_true("ui" %in% names(result))
  expect_true("server" %in% names(result))
  expect_true("page_id" %in% names(result))
})

test_that("materialise.phs_topic generates page_id from title", {
  topic <- phs_topic(
    "Vaccines",
    phs_page("MMR", phs_text("MMR info"))
  )
  result <- materialise(topic, context = list(page_index = 1L))
  expect_equal(result$page_id, "vaccines")
})

test_that("materialise.phs_topic uses custom id", {
  topic <- phs_topic("Vaccines",
    phs_page("MMR", phs_text("MMR")),
    id = "vax"
  )
  result <- materialise(topic, context = list(page_index = 1L))
  expect_equal(result$page_id, "vax")
})

test_that("materialise.phs_topic returns child pages for individual module wrapping", {
  topic <- phs_topic(
    "Data",
    phs_page(
      "Tables",
      phs_section("T1", phs_table(data.frame(x = 1)))
    ),
    phs_page("Text Only", phs_text("Just text"))
  )
  result <- materialise(topic, context = list(page_index = 1L))
  # Topics don't have their own server - they return child_pages
  expect_null(result$server)
  expect_true(!is.null(result$child_pages))
  expect_equal(length(result$child_pages), 2)
  # First child page should have a server (has table)
  expect_true(is.function(result$child_pages[[1]]$server))
  # Second child page should have NULL server (text only)
  expect_null(result$child_pages[[2]]$server)
})

test_that("materialise.phs_topic returns child pages even when no servers needed", {
  topic <- phs_topic(
    "Info",
    phs_page("A", phs_text("Text A")),
    phs_page("B", phs_text("Text B"))
  )
  result <- materialise(topic, context = list(page_index = 1L))
  expect_null(result$server)
  expect_true(!is.null(result$child_pages))
  expect_equal(length(result$child_pages), 2)
})


# ==============================================================================
# materialise.phs_page
# ==============================================================================

test_that("materialise.phs_page renders nav_panel", {
  page <- phs_page("Summary", phs_text("Hello"))
  result <- materialise(page)
  # bslib::nav_panel returns a specific structure
  expect_true("ui" %in% names(result))
})

test_that("materialise.phs_page includes page title", {
  page <- phs_page("My Page", phs_text("Content"))
  result <- materialise(page)
  # The nav_panel stores the title
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("Content", html))
})

test_that("materialise.phs_page composes child servers", {
  page <- phs_page(
    "Data",
    phs_section(
      "Tables",
      phs_table(data.frame(x = 1))
    )
  )
  result <- materialise(page)
  expect_true(is.function(result$server))
})

test_that("materialise.phs_page returns NULL server when no children need it", {
  page <- phs_page(
    "Text Only",
    phs_section("Info", phs_text("Just text"))
  )
  result <- materialise(page)
  expect_null(result$server)
})


# ==============================================================================
# Integration: full hierarchy
# ==============================================================================

test_that("full page hierarchy materialises end to end", {
  page <- phs_page(
    "Summary",
    phs_section("KPIs",
      layout = "columns",
      phs_kpi("A", 100, trend = "+5%"),
      phs_kpi("B", 200, trend = "-3%", theme = "danger")
    ),
    phs_section(
      "Content",
      phs_text("Some analysis."),
      phs_table(data.frame(x = 1:3, y = 4:6), caption = "Test Data")
    )
  )

  result <- materialise(page, context = list(page_index = 1))

  # Should produce a valid UI

  expect_true("ui" %in% names(result))
  html <- htmltools::renderTags(result$ui)$html
  expect_true(grepl("100", html))
  expect_true(grepl("200", html))
  expect_true(grepl("analysis", html))
  expect_true(grepl("Test Data", html))

  # Should have a composed server (from the table)
  expect_true(is.function(result$server))
})


# ==============================================================================
# Namespace verification tests (prevent regression of ID mismatch bugs)
# ==============================================================================

test_that("materialise.phs_table server uses namespaced ID", {
  tbl <- phs_table(data.frame(x = 1:3))
  page_ns <- shiny::NS("page1")

  result <- materialise(tbl, ns = page_ns, context = list(
    page_index = 1, section_index = 1, item_index = 1
  ))

  # Extract output ID from server function by capturing assignments
  test_env <- new.env()
  test_env$output <- new.env()

  # Track what IDs are registered
  registered_ids <- character(0)
  makeActiveBinding("[[<-", function(value) {
    function(x, i, value) {
      registered_ids <<- c(registered_ids, i)
      assign(i, value, envir = test_env$output)
      test_env$output
    }
  }, test_env$output)

  # Run server function
  result$server(NULL, test_env$output, NULL)

  # Server now uses BARE ID "pg1-sec1-table1" (moduleServer will namespace it)
  # NOT the full namespaced ID "page1-pg1-sec1-table1"
  expect_true(exists("pg1-sec1-table1", envir = test_env$output) ||
                any(grepl("pg1-sec1-table1", ls(test_env$output))))
})

test_that("materialise.phs_chart server uses namespaced ID", {
  chart <- phs_chart(function() plot(1:10))
  page_ns <- shiny::NS("home")

  result <- materialise(chart, ns = page_ns, context = list(
    page_index = 1, section_index = 2, item_index = 1
  ))

  # Extract output ID from server function
  test_env <- new.env()
  test_env$output <- new.env()

  # Run server function
  result$server(NULL, test_env$output, NULL)

  # Server now uses BARE ID "pg1-sec2-chart1" (moduleServer will namespace it)
  # NOT the full namespaced ID "home-pg1-sec2-chart1"
  expect_true(exists("pg1-sec2-chart1", envir = test_env$output) ||
                any(grepl("pg1-sec2-chart1", ls(test_env$output))))
})

test_that("materialise.phs_table UI and server IDs match", {
  tbl <- phs_table(data.frame(x = 1:3))
  page_ns <- shiny::NS("mypage")

  result <- materialise(tbl, ns = page_ns, context = list(
    page_index = 1, section_index = 1, item_index = 1
  ))

  # Extract ID from UI
  ui_html <- htmltools::renderTags(result$ui)$html

  # UI should contain the namespaced ID
  expect_true(grepl("mypage-pg1-sec1-table1", ui_html))

  # Server uses bare ID (moduleServer will namespace to match UI)
  test_env <- new.env()
  test_env$output <- new.env()
  result$server(NULL, test_env$output, NULL)

  # Server writes to bare ID "pg1-sec1-table1"
  expect_true(exists("pg1-sec1-table1", envir = test_env$output) ||
                any(grepl("pg1-sec1-table1", ls(test_env$output))))
})

test_that("materialise.phs_chart UI and server IDs match", {
  chart <- phs_chart(function() plot(1:10))
  page_ns <- shiny::NS("chartpage")

  result <- materialise(chart, ns = page_ns, context = list(
    page_index = 1, section_index = 1, item_index = 1
  ))

  # Extract ID from UI
  ui_html <- htmltools::renderTags(result$ui)$html

  # UI should contain the namespaced ID
  expect_true(grepl("chartpage-pg1-sec1-chart1", ui_html))

  # Server uses bare ID (moduleServer will namespace to match UI)
  test_env <- new.env()
  test_env$output <- new.env()
  result$server(NULL, test_env$output, NULL)

  # Server writes to bare ID "pg1-sec1-chart1"
  expect_true(exists("pg1-sec1-chart1", envir = test_env$output) ||
                any(grepl("pg1-sec1-chart1", ls(test_env$output))))
})
