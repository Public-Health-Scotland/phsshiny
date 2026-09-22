# Findings an automated accessibility scan raised against a built
# application. Each one is checked against the page the application actually
# serves, because every one of them was invisible to a test that only looked
# at a component.

# The built app holds its page as a request handler rather than a tag, so a
# test that needs the markup asks the handler for the landing page, the same
# way test-build_publication.R does.
served_html <- function(app) {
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

a11y_app <- function() {
  phs_app(
    title = "Accessibility test",
    home_page = phs_home_page(phs_text("Hello")),
    pages = list(phs_page("Second", phs_text("More")))
  )
}

test_that("the served page declares its language", {
  # A screen reader picks its pronunciation from this attribute. Without it
  # the reader hears English read with whatever voice the browser happened to
  # default to.
  doc <- xml2::read_html(served_html(a11y_app()))
  root <- xml2::xml_find_first(doc, "/html")
  expect_false(inherits(root, "xml_missing"))
  expect_equal(xml2::xml_attr(root, "lang"), "en")
})

test_that("the navigation list contains only list items", {
  # A list whose children are not list items is announced with the wrong item
  # count, and the gap that pushes the menu to the right is read as though it
  # were a destination.
  doc <- xml2::read_html(served_html(a11y_app()))
  nav <- xml2::xml_find_first(doc, paste0("//ul[@id='", NAV_ID, "']"))
  expect_false(inherits(nav, "xml_missing"))
  children <- xml2::xml_name(xml2::xml_children(nav))
  expect_gt(length(children), 0L)
  expect_equal(unique(children), "li")
})

test_that("the served page carries the favicon", {
  # The icon arrives through a dependency rather than a wrapper around the
  # page, so this confirms it still reaches the head after that change.
  doc <- xml2::read_html(served_html(a11y_app()))
  icon <- xml2::xml_find_first(doc, "//link[@rel='icon']")
  expect_false(inherits(icon, "xml_missing"))
  expect_equal(xml2::xml_attr(icon, "href"), "phsshiny/favicon.ico")
})

test_that("the served page names no external font host", {
  # The cheapest lock on the property the packaged faces exist for, that an
  # application asks nothing of another host while a page loads. A server
  # with no route out would otherwise serve a page whose text waits on a
  # request that never completes.
  expect_false(
    grepl("fonts\\.googleapis|fonts\\.gstatic", served_html(a11y_app()))
  )
})

# ------------------------------------------------------------------------------
# Colour and contrast
# ------------------------------------------------------------------------------
# The ratios are computed rather than compared against a known hex, so a
# later change to the palette is caught by the same test instead of
# passing because the hex it was pinned to never moved.

relative_luminance <- function(hex) {
  hex <- sub("^#", "", hex)
  channels <- strtoi(substring(hex, c(1, 3, 5), c(2, 4, 6)), 16L) / 255
  linear <- ifelse(
    channels <= 0.03928,
    channels / 12.92,
    ((channels + 0.055) / 1.055)^2.4
  )
  sum(linear * c(0.2126, 0.7152, 0.0722))
}

contrast_ratio <- function(a, b) {
  la <- relative_luminance(a)
  lb <- relative_luminance(b)
  (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
}

# The stylesheets are read from the installed package when there is one and
# from the source tree otherwise, so the same test runs either way.
scss_path <- function(...) {
  path <- system.file("sass", ..., package = "phsshiny")
  if (!nzchar(path)) path <- file.path("../../inst/sass", ...)
  path
}

declared_value <- function(lines, pattern) {
  hit <- grep(pattern, lines, value = TRUE)[1]
  trimws(sub(";.*$", "", sub("^[^:]*:", "", hit)))
}

brand_value <- function(name) {
  lines <- readLines(scss_path("phs-brand.scss"), warn = FALSE)
  value <- declared_value(lines, paste0("^\\$", name, "\\s*:"))
  # A token may be written as the name of another token. Following one hop
  # means the measured value is the one the stylesheet hands the browser
  # rather than whatever an intermediate name happens to hold.
  if (grepl("^\\$", value)) {
    value <- declared_value(lines, paste0("^\\", value, "\\s*:"))
  }
  value
}

# The dark theme's colours are custom properties inside a mixin, so the
# value is read from that block rather than from a top-level token.
dark_mode_value <- function(property) {
  lines <- readLines(scss_path("phs-theme-modes.scss"), warn = FALSE)
  block <- scss_block(lines, grep("@mixin\\s+phs-dark-mode-colors", lines)[1])
  value <- declared_value(block, paste0("^\\s*", property, "\\s*:"))
  # A custom property is often set from a brand token by interpolation.
  if (grepl("^#\\{\\$", value)) {
    value <- brand_value(sub("\\}$", "", sub("^#\\{\\$", "", value)))
  }
  value
}

# The declarations belonging to one rule, from the line its selector or
# mixin name sits on. Selectors are comma-separated across several lines
# before the shared block opens, so this walks forward to the opening brace
# and then on to its matching close.
scss_block <- function(lines, start) {
  count_char <- function(line, char) {
    lengths(regmatches(line, gregexpr(char, line, fixed = TRUE)))
  }
  # A rule that is not there has no declarations, and reporting that as an
  # empty block lets the test that asked for it fail on what it expected
  # to find rather than on the search running off the end of the file.
  if (length(start) != 1L || is.na(start)) {
    return(character(0))
  }
  i <- start
  while (i <= length(lines) && !grepl("{", lines[i], fixed = TRUE)) i <- i + 1
  if (i > length(lines)) {
    return(character(0))
  }
  depth <- count_char(lines[i], "{") - count_char(lines[i], "}")
  block <- lines[i]
  j <- i + 1
  while (j <= length(lines) && depth > 0) {
    block <- c(block, lines[j])
    depth <- depth + count_char(lines[j], "{") - count_char(lines[j], "}")
    j <- j + 1
  }
  block
}

# The light theme's colours are custom properties on the root rule.
light_mode_value <- function(property) {
  lines <- readLines(scss_path("phs-theme-modes.scss"), warn = FALSE)
  block <- scss_block(lines, grep("^:root\\s*\\{", lines)[1])
  value <- declared_value(block, paste0("^\\s*", property, "\\s*:"))
  if (grepl("^#\\{\\$", value)) {
    value <- brand_value(sub("\\}$", "", sub("^#\\{\\$", "", value)))
  }
  value
}

test_that("the contrast helper agrees with a known pair", {
  # Black on white is 21 to 1 by definition, so a helper that gets this
  # wrong cannot be trusted about anything else.
  expect_equal(round(contrast_ratio("#000000", "#ffffff")), 21)
})

test_that("a link passes AA on every surface the package puts one on", {
  # The token read here is the one the stylesheet hands the browser, so
  # pointing links at a different colour moves this measurement with them.
  link <- brand_value("link-color")
  for (surface in c("#ffffff", "#f5f5f5")) {
    expect_gte(
      contrast_ratio(link, surface), 4.5,
      label = paste("link on", surface)
    )
  }
})

test_that("a link passes AA on every dark surface the package puts one on", {
  # The dark theme is a supported mode rather than a courtesy, so its link
  # colour is measured against the page background and the raised surface
  # a card sits on, the two colours a link is ever read against.
  link <- dark_mode_value("--phs-color-link")
  surfaces <- c(
    dark_mode_value("--phs-color-bg"),
    dark_mode_value("--phs-color-surface")
  )
  for (surface in surfaces) {
    expect_gte(
      contrast_ratio(link, surface), 4.5,
      label = paste("dark link on", surface)
    )
  }
})

test_that("links carry more than colour", {
  # A reader who cannot distinguish the link colour from the text around
  # it needs another cue, which WCAG 1.4.1 requires. This looks inside the
  # content link rule's own block rather than anywhere in the file, because
  # the file also switches decoration off in the places where an underline
  # would read as a mark rather than as a cue.
  lines <- readLines(scss_path("phs-base.scss"), warn = FALSE)
  selector_lines <- grep(
    "a:not(.btn):not(.nav-link):not(.dropdown-item):not(.phs-card a)",
    lines,
    fixed = TRUE
  )
  expect_gt(length(selector_lines), 0L)
  block <- scss_block(lines, selector_lines[1])
  expect_true(any(grepl("text-decoration:\\s*underline", block)))
})

test_that("every icon or badge link in the footer overrides text-decoration", {
  # Every plain anchor inherits an underline from Bootstrap's own base
  # style unless something more specific cancels it. A footer link styled
  # to look like an icon or a badge relies on its own rule to do that
  # cancelling, so a future one added without a text-decoration
  # declaration would silently pick up an underline that reads as a mark
  # drawn on the icon or badge rather than as a link cue. This walks the
  # stylesheet's own nesting depth to check each icon/badge selector's
  # immediate declarations (not a nested hover or child rule), because a
  # declaration buried under `&:hover` would leave the resting state
  # uncovered.
  #
  # This is a stylesheet-level stand-in for computing the actual style in
  # a browser, which the suite cannot do. It catches an icon or badge
  # selector added to this file with no text-decoration of its own, but it
  # cannot tell whether the declared value is the right one, whether a
  # later rule in the cascade overrides it back, or whether a selector
  # that reads as an icon without "icon" or "badge" in its name exists.
  path <- if (nzchar(system.file(
    "sass", "components", "_footer.scss",
    package = "phsshiny"
  ))) {
    system.file("sass", "components", "_footer.scss", package = "phsshiny")
  } else {
    "../../inst/sass/components/_footer.scss"
  }
  lines <- readLines(path, warn = FALSE)

  count_char <- function(line, char) {
    lengths(regmatches(line, gregexpr(char, line, fixed = TRUE)))
  }

  missing <- character(0)
  i <- 1
  while (i <= length(lines)) {
    line <- lines[i]
    is_selector_line <- grepl("^\\s*[.&][^{]*\\{\\s*$", line)
    names_icon_or_badge <- grepl("icon|badge", line, ignore.case = TRUE)
    if (is_selector_line && names_icon_or_badge) {
      selector <- trimws(sub("\\{\\s*$", "", line))
      depth <- 1
      found <- FALSE
      j <- i + 1
      while (j <= length(lines) && depth > 0) {
        body_line <- lines[j]
        if (depth == 1 && grepl("text-decoration\\s*:", body_line)) {
          found <- TRUE
        }
        depth <- depth + count_char(body_line, "{") - count_char(body_line, "}")
        j <- j + 1
      }
      if (!found) missing <- c(missing, selector)
    }
    i <- i + 1
  }

  expect_equal(missing, character(0))
})

test_that("a card's own footer text link keeps its underline", {
  # A link inside a card, such as a chart's download control or a table's
  # sort tab, already reads as a control from its shape, so the general
  # underline rule leaves anything inside `.phs-card` alone. The "About
  # this data" link in a table's footer is not a control though, it sits
  # in a line of prose next to the source and coverage text, so it needs
  # the same underline WCAG 1.4.1 requires of any other content link. This
  # checks that the stylesheet still carries a rule punching that
  # exception back open for the card's own metadata and footer text.
  #
  # This is a stylesheet-level stand-in for computing the actual style in
  # a browser, which the suite cannot do. It confirms the escape-hatch
  # selector and its underline declaration are still present in source,
  # but it cannot compute cascade order the way a browser does, so it
  # would not catch a later, more specific rule putting
  # `text-decoration: none` back on that same link, and it says nothing
  # about the contrast ratio the underline is compensating for.
  lines <- readLines(scss_path("phs-base.scss"), warn = FALSE)
  selector_lines <- grep(".phs-card .phs-table-footer a", lines, fixed = TRUE)
  expect_gt(length(selector_lines), 0L)
  block <- scss_block(lines, selector_lines[1])
  expect_true(any(grepl("text-decoration:\\s*underline", block)))
})

test_that("a loading placeholder stands out from the card in both themes", {
  # A placeholder the eye cannot find makes a loading card look empty.
  # Placeholders are decorative and hidden from assistive technology, so
  # no WCAG ratio applies to them, but they still have to be seen, and
  # 1.5 to 1 against the card they sit on is the floor held here.
  light <- contrast_ratio(
    light_mode_value("--phs-color-skeleton"),
    light_mode_value("--phs-color-surface")
  )
  dark <- contrast_ratio(
    dark_mode_value("--phs-color-skeleton"),
    dark_mode_value("--phs-color-surface")
  )
  expect_gte(light, 1.5, label = "light placeholder against the card")
  expect_gte(dark, 1.5, label = "dark placeholder against the card")
})

test_that("the disconnect banner's text passes AA in the light theme", {
  # The banner takes the warning colours the application banners use. The
  # dark theme's warning background is translucent over the page, so it is
  # measured in the browser rather than here.
  fg <- light_mode_value("--phs-color-alert-warning-fg")
  bg <- light_mode_value("--phs-color-alert-warning-bg")
  expect_gte(contrast_ratio(fg, bg), 4.5)
})

test_that("an outline button passes AA in the dark theme", {
  # Bootstrap draws an outline button in the primary colour, which stays the
  # dark brand purple unless the dark theme says otherwise, and the package
  # uses outline buttons for Edit filters and the chart Controls trigger.
  lines <- readLines(scss_path("phs-theme-modes.scss"), warn = FALSE)
  dark <- scss_block(lines, grep("@mixin\\s+phs-dark-mode-colors", lines)[1])
  button <- scss_block(dark, grep("\\.btn-outline-primary", dark)[1])
  expect_true(any(grepl("--bs-btn-color:\\s*var\\(--phs-color-primary\\)", button)))
  expect_true(any(grepl("--bs-btn-border-color:\\s*var\\(--phs-color-primary\\)", button)))

  primary <- dark_mode_value("--phs-color-primary")
  surfaces <- c(dark_mode_value("--phs-color-bg"), dark_mode_value("--phs-color-surface"))
  for (surface in surfaces) {
    expect_gte(contrast_ratio(primary, surface), 4.5, label = paste("outline on", surface))
  }

  # Hovering fills the button, so its text takes the page colour on the fill.
  expect_true(any(grepl("--bs-btn-hover-color:\\s*var\\(--phs-color-bg\\)", button)))
  expect_gte(contrast_ratio(dark_mode_value("--phs-color-bg"), primary), 4.5)
})
