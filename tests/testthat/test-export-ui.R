# One Download button per chart and table opens a shared dialog. The button
# carries what the dialog needs, and the dialog is only added to apps that
# have something to download.

render_html <- function(tag) as.character(htmltools::renderTags(tag)$html)

# The built app holds its page as a request handler rather than a tag, so a
# test that needs the app's markup asks the handler for the landing page,
# the same way test-build_publication.R does.
rendered_app_html <- function(app) {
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

test_that("a table card has one Download button and a hidden link", {
  card <- materialise(phs_table(data.frame(x = 1), caption = "Cases by board"))
  html <- render_html(card$ui)
  expect_match(html, "data-phs-export=\"[^\"]*table1\"")
  expect_match(html, "data-phs-export-kind=\"table\"", fixed = TRUE)
  expect_match(html, "data-phs-export-stem=\"Cases_by_board\"", fixed = TRUE)
  expect_match(html, "data-phs-export-all-rows=\"false\"", fixed = TRUE)
  expect_match(
    html,
    "table1_export\"[^>]*shiny-download-link|shiny-download-link[^>]*table1_export\""
  )
  expect_no_match(html, "Download CSV", fixed = TRUE)
  expect_equal(lengths(regmatches(html, gregexpr("data-phs-export=", html))), 1L)
})

test_that("a chart card has one Download button whatever its tabs", {
  chart <- phs_chart(data.frame(x = 1:3, y = 1:3), function(d) plot(d$x, d$y),
    title = "Admissions", alt_text = "Rising", download_all_rows = TRUE
  )
  html <- render_html(materialise(chart)$ui)
  expect_match(html, "data-phs-export-kind=\"chart\"", fixed = TRUE)
  expect_match(html, "data-phs-export-engine=\"plot\"", fixed = TRUE)
  expect_match(html, "data-phs-export-all-rows=\"true\"", fixed = TRUE)
  expect_match(html, "data-phs-export-alt=\"Rising\"", fixed = TRUE)
  expect_no_match(html, "Export image", fixed = TRUE)
  expect_no_match(html, "Download table", fixed = TRUE)
  expect_no_match(html, "_download_table", fixed = TRUE)
})

test_that("a component with download = FALSE has no button", {
  html <- render_html(materialise(phs_table(data.frame(x = 1), download = FALSE))$ui)
  expect_no_match(html, "data-phs-export", fixed = TRUE)
})

test_that("the dialog is a labelled modal with every field", {
  html <- as.character(build_export_dialog())
  expect_match(html, "id=\"phs-export-dialog\"", fixed = TRUE)
  expect_match(html, "aria-labelledby=\"phs-export-dialog-title\"", fixed = TRUE)
  for (field in c("what", "image-format", "data-format", "size", "annotate", "rows", "filename")) {
    expect_match(html, paste0("data-phs-export-field=\"", field, "\""), fixed = TRUE)
  }
  expect_match(html, "role=\"status\"", fixed = TRUE)
})

test_that("the app includes the dialog only when something downloads", {
  with_dl <- phs_app(
    title = "T",
    home_page = phs_home_page(phs_section("S", phs_table(data.frame(x = 1)))),
    pages = list(phs_page("P", phs_section("S", phs_text("filler"))))
  )
  without_dl <- phs_app(
    title = "T",
    home_page = phs_home_page(phs_section(
      "S", phs_table(data.frame(x = 1), download = FALSE)
    )),
    pages = list(phs_page("P", phs_section("S", phs_text("filler"))))
  )
  expect_match(rendered_app_html(with_dl), "phs-export-dialog", fixed = TRUE)
  expect_no_match(rendered_app_html(without_dl), "phs-export-dialog", fixed = TRUE)
})

test_that("summarise_app_data counts components with downloads", {
  pages <- list(phs_page("P", phs_section("S",
    phs_table(data.frame(x = 1)),
    phs_table(data.frame(x = 1), download = FALSE)
  )))
  expect_identical(summarise_app_data(pages, list())$downloads, 1L)
})
