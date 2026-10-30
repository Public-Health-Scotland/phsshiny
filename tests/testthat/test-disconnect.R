# When the connection to the server drops, a reader keeps a readable page
# and is told plainly what no longer works, rather than seeing everything
# greyed out. Controls that would do nothing are frozen, so the figures on
# screen are never shown under filter settings they no longer match.

disconnect_served_html <- function(app) {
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

test_that("phs_disconnect_dependency returns the disconnect script", {
  dep <- phs_disconnect_dependency()
  expect_s3_class(dep, "html_dependency")
  expect_equal(dep$name, "phs-disconnect")
  expect_equal(dep$script, "phs-disconnect.js")
})

test_that("every application carries the disconnect script and an empty banner", {
  app <- phs_app(
    title = "Disconnect test",
    home_page = phs_home_page(phs_text("Welcome"))
  )
  html <- disconnect_served_html(app)
  expect_true(grepl("phs-disconnect.js", html, fixed = TRUE))

  doc <- xml2::read_html(html)
  banner <- xml2::xml_find_all(doc, "//*[@id='phs-disconnect-banner']")
  expect_length(banner, 1L)
  # An alert is announced when content arrives in it, so the region is
  # on the page from the start and stays empty until the connection
  # drops. A region added at that moment is not reliably announced.
  expect_equal(xml2::xml_attr(banner, "role"), "alert")
  expect_equal(trimws(xml2::xml_text(banner)), "")

  # The words live in the page rather than in the script, so they are
  # read and changed alongside the rest of the package's text.
  content <- xml2::xml_find_all(doc, "//template[@id='phs-disconnect-content']")
  expect_length(content, 1L)
  reload <- xml2::xml_find_all(
    content, ".//button[contains(@class, 'phs-disconnect-banner__reload')]"
  )
  expect_length(reload, 1L)
  expect_equal(xml2::xml_attr(reload, "type"), "button")
})

js_dir <- system.file("www", "js", package = "phsshiny")
if (!nzchar(js_dir)) js_dir <- "../../inst/www/js"
disconnect_js <- readLines(file.path(js_dir, "phs-disconnect.js"), warn = FALSE)
busy_js <- readLines(file.path(js_dir, "phs-busy-state.js"), warn = FALSE)

has <- function(lines, text) any(grepl(text, lines, fixed = TRUE))

# The body of the block that opens with `opener`, found by counting braces
# from the first one after it, so a test can ask what a particular handler
# or function does rather than whether a word appears anywhere in the file.
js_block <- function(lines, opener) {
  text <- paste(lines, collapse = "\n")
  at <- regexpr(opener, text, fixed = TRUE)
  if (at < 0) {
    return("")
  }
  chars <- strsplit(substring(text, at), "", fixed = TRUE)[[1]]
  depth <- 0L
  opened <- FALSE
  for (i in seq_along(chars)) {
    if (chars[[i]] == "{") {
      depth <- depth + 1L
      opened <- TRUE
    } else if (chars[[i]] == "}") {
      depth <- depth - 1L
      if (opened && depth == 0L) {
        return(paste(chars[seq_len(i)], collapse = ""))
      }
    }
  }
  ""
}

test_that("the banner appears when the connection drops and goes if it returns", {
  dropped <- js_block(disconnect_js, '"shiny:disconnected"')
  expect_match(dropped, "showBanner()", fixed = TRUE)
  returned <- js_block(disconnect_js, '"shiny:connected"')
  expect_match(returned, "hideBanner()", fixed = TRUE)
})

test_that("controls that need the server are frozen rather than left doing nothing", {
  # A filter that still moves but changes nothing would leave the figures
  # on screen under a setting they no longer match.
  expect_match(js_block(disconnect_js, '"shiny:disconnected"'), "freeze()", fixed = TRUE)
  freeze <- js_block(disconnect_js, "function freeze()")
  expect_match(freeze, ".phs-control-panel", fixed = TRUE)
  expect_match(freeze, ".shiny-download-link", fixed = TRUE)
  # The visible Download button that opens the export dialog is a plain
  # button rather than a download link itself, so it needs its own entry
  # in the freeze list to read as unavailable like other downloads.
  expect_match(freeze, "[data-phs-export]", fixed = TRUE)
  expect_match(js_block(disconnect_js, "function disable("), "el.disabled = true", fixed = TRUE)
  expect_match(js_block(disconnect_js, "function freezeLink("), "aria-disabled", fixed = TRUE)
  # The navigation tabs are a Shiny input too, but moving between pages
  # already drawn still works, so they are left alone.
  expect_match(js_block(disconnect_js, "function exempt("), ".navbar", fixed = TRUE)
})

test_that("a filter sidebar is frozen and paused on disconnect", {
  # A page or global panel renders as an aside carrying phs-filter-sidebar,
  # not phs-control-panel, so both the freeze pass and the paused note it
  # adds need to reach that class directly, not only the component toolbar,
  # which does carry phs-control-panel.
  freeze <- js_block(disconnect_js, "function freeze()")
  expect_match(freeze, ".phs-filter-sidebar", fixed = TRUE)
  region <- js_block(disconnect_js, "function freezeRegion(")
  expect_match(region, 'classList.contains("phs-filter-sidebar")', fixed = TRUE)
})

test_that("frozen controls stay readable to assistive technology", {
  # A disabled control is still read out, with its value, as unavailable.
  # Hiding the controls instead would leave a screen reader with no way to
  # tell what the figures were filtered by.
  expect_false(has(disconnect_js, 'setAttribute("inert"'))
  expect_false(has(disconnect_js, "aria-hidden"))
  region <- js_block(disconnect_js, "function freezeRegion(")
  expect_match(region, "disable)", fixed = TRUE)
  # Anything focusable that is not a native control leaves the tab order
  # and is announced as unavailable.
  expect_match(js_block(disconnect_js, "function unfocus("), "aria-disabled", fixed = TRUE)
  # The panel points assistive technology at the note saying why. The call
  # is matched across whatever line breaks the formatter puts in it.
  expect_match(region, 'setAttribute\\(\\s*"aria-describedby"', perl = TRUE)
})

test_that("a frozen link cannot be followed", {
  # A frozen link keeps its pointer events, so the cursor over it can say
  # it is unavailable, and its clicks are stopped instead.
  block <- js_block(disconnect_js, "function blockFrozenClicks(")
  expect_match(block, "preventDefault()", fixed = TRUE)
  expect_match(block, "data-phs-frozen", fixed = TRUE)
  expect_true(has(disconnect_js, 'addEventListener("click", blockFrozenClicks, true)'))
})

test_that("everything frozen is undone if the connection returns", {
  returned <- js_block(disconnect_js, '"shiny:connected"')
  expect_match(returned, "thaw()", fixed = TRUE)
  expect_match(returned, "unmarkPlaceholders()", fixed = TRUE)
  thaw <- js_block(disconnect_js, "function thaw()")
  expect_match(thaw, "el.disabled = false", fixed = TRUE)
  expect_match(thaw, "aria-describedby", fixed = TRUE)
})

test_that("a placeholder that can no longer load says so", {
  expect_match(js_block(disconnect_js, '"shiny:disconnected"'), "markPlaceholders()", fixed = TRUE)
  expect_match(
    js_block(disconnect_js, "function markPlaceholders()"),
    "phs-skeleton--unavailable",
    fixed = TRUE
  )
})

test_that("reloading keeps the reader on the page they were reading", {
  # The address carries the page, and a session opened on it renders it
  # first, so a plain reload returns the reader to where they were.
  expect_match(
    js_block(disconnect_js, '".phs-disconnect-banner__reload"'),
    "location.reload()",
    fixed = TRUE
  )
})

test_that("a disconnected page shows no card as busy", {
  # Nothing can finish recomputing once the connection has gone, so a busy
  # bar left running would promise work that is not happening.
  expect_match(js_block(disconnect_js, '"shiny:disconnected"'), "aria-busy", fixed = TRUE)
  expect_match(js_block(busy_js, "function refresh("), "phs-disconnected", fixed = TRUE)
})

test_that("the banner replaces Shiny's grey overlay", {
  scss <- system.file("sass", "components", "_disconnect.scss", package = "phsshiny")
  if (!nzchar(scss)) scss <- "../../inst/sass/components/_disconnect.scss"
  lines <- readLines(scss, warn = FALSE)
  text <- gsub("\\s+", " ", paste(sub("(^|\\s)//.*$", "", lines), collapse = " "))
  expect_true(grepl("#shiny-disconnected-overlay { display: none; }", text, fixed = TRUE))
  # It stays in view under the navigation and any application banner.
  expect_true(grepl(
    "top: calc(var(--phs-navbar-height) + var(--phs-banner-height))", text,
    fixed = TRUE
  ))
  # It stays in view at every width, a narrow screen included, so the
  # banner's own rule sticks and nothing inside it switches that off.
  banner <- regmatches(text, regexpr("\\.phs-disconnect-banner \\{[^}]*\\}", text))
  expect_length(banner, 1L)
  expect_match(banner, "position: sticky", fixed = TRUE)
  expect_false(grepl("static|@include|@media", banner))
})

test_that("hovering a frozen control shows it cannot be used", {
  scss <- system.file("sass", "components", "_disconnect.scss", package = "phsshiny")
  if (!nzchar(scss)) scss <- "../../inst/sass/components/_disconnect.scss"
  lines <- readLines(scss, warn = FALSE)
  text <- gsub("\\s+", " ", paste(sub("(^|\\s)//.*$", "", lines), collapse = " "))
  expect_true(grepl("[data-phs-frozen] { cursor: not-allowed; }", text, fixed = TRUE))
  # Bootstrap turns pointer events off on a disabled button, which would
  # show the page's cursor instead, so they are turned back on for frozen
  # controls.
  expect_true(grepl(
    '.btn[data-phs-frozen="control"]:disabled', text,
    fixed = TRUE
  ))
})

test_that("the disconnect banner still offsets from the whole sticky stack", {
  # The navbar and the application banner each publish their height, and
  # anything pinned beneath them reads the sum. Space added above the page
  # title must come from the header rather than from either of those, or
  # this offset has to move with it.
  body <- rule_body(
    scss_rules("components", "_disconnect.scss"),
    ".phs-disconnect-banner"
  )

  expect_match(body, "--phs-navbar-height", fixed = TRUE)
  expect_match(body, "--phs-banner-height", fixed = TRUE)
})
