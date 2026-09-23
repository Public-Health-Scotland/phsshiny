# The Filters control lives in the navbar so it never floats over content and
# is reachable at every width. It is only rendered for an app whose pages hold
# filters, and the script decides which pages show it.

render_html <- function(tag) as.character(htmltools::renderTags(tag)$html)

# phs_app() returns a shiny.appobj, which holds its page as a request
# handler rather than a tag - see rendered_app_html() in
# test-build_publication.R, matched here so both files ask the app for its
# markup the same way.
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

test_that("an app with filters gets a navbar Filters control", {
  # type = "data_explorer" so the app needs no home_page - phs_app()
  # requires one for type = "publication" (see test-phs_app.R), which the
  # markup this test checks does not depend on.
  app <- phs_app(
    type = "data_explorer",
    title = "T",
    global_controls = list(
      phs_filter_select("year", "Year", "Year", c("2024", "2025"))
    ),
    pages = list(phs_page("P", phs_section("S", phs_text("x"))))
  )
  html <- rendered_app_html(app)
  expect_match(html, "phs-navbar-filters", fixed = TRUE)
  expect_match(html, "aria-expanded=\"false\"", fixed = TRUE)
  expect_match(html, "phs-navbar-filters__count", fixed = TRUE)
})

test_that("an app with no filters has no navbar Filters control", {
  app <- phs_app(
    type = "data_explorer",
    title = "T",
    pages = list(phs_page("P", phs_section("S", phs_text("x"))))
  )
  expect_no_match(rendered_app_html(app), "phs-navbar-filters", fixed = TRUE)
})

test_that("the navbar Filters control sits in the always-visible header row", {
  # .navbar-header holds the brand and the mobile menu toggle and is never
  # display:none. .navbar-collapse is what collapses to nothing until a
  # narrow-screen reader opens the menu - the control must render before
  # that div starts, not inside it, so it is reachable without opening
  # anything.
  app <- phs_app(
    type = "data_explorer",
    title = "T",
    global_controls = list(
      phs_filter_select("year", "Year", "Year", c("2024", "2025"))
    ),
    pages = list(phs_page("P", phs_section("S", phs_text("x"))))
  )
  html <- rendered_app_html(app)
  header_at <- regexpr("class=\"navbar-header\"", html, fixed = TRUE)[1]
  control_at <- regexpr("phs-navbar-filters", html, fixed = TRUE)[1]
  collapse_at <- regexpr("class=\"navbar-collapse", html, fixed = TRUE)[1]
  expect_true(header_at > 0 && collapse_at > 0)
  expect_true(header_at < control_at && control_at < collapse_at)
})

test_that("the sidebar no longer carries its own tab or drawer button", {
  result <- materialise(
    phs_control_panel(phs_filter_select("b", "Board", "Board", c("A", "B"))),
    ns = shiny::NS("p"),
    context = list(page_id = "p", scope = "page", content_page_count = 2L)
  )
  html <- render_html(result$ui)
  expect_no_match(html, "phs-filter-sidebar__tab", fixed = TRUE)
  expect_no_match(html, "phs-filter-drawer-toggle", fixed = TRUE)
})
