# render_markdown() is the only path from markdown to HTML. Text a reader
# sees can come from a pipeline author or a template, so anything that
# could run as script is removed before it reaches the page.

test_that("script elements are removed entirely", {
  out <- as.character(render_markdown("Hello <script>alert(1)</script> there"))
  expect_no_match(out, "<script")
  expect_no_match(out, "alert(1)", fixed = TRUE)
  expect_match(out, "Hello")
})

test_that("event handler attributes are stripped", {
  out <- as.character(render_markdown('<div onclick="x()">raw block</div>'))
  expect_no_match(out, "onclick")
  expect_match(out, "raw block")
})

test_that("javascript addresses are dropped, web addresses kept", {
  out <- as.character(render_markdown(
    "[bad](javascript:alert(1)) and [ok](https://example.org) and [rel](#top)"
  ))
  expect_no_match(out, "javascript:")
  expect_match(out, 'href="https://example.org"', fixed = TRUE)
  expect_match(out, 'href="#top"', fixed = TRUE)
})

test_that("ordinary markdown structure survives", {
  md <- paste0(
    "# Title\n\nSome **bold** and `code`.\n\n- one\n- two\n\n```\nx <- 1\n```\n\n",
    "| a | b |\n|---|---|\n| 1 | 2 |"
  )
  out <- as.character(render_markdown(md))
  expect_match(out, "<h1")
  expect_match(out, "<strong>bold</strong>", fixed = TRUE)
  expect_match(out, "<code>code</code>", fixed = TRUE)
  expect_match(out, "<li>one</li>", fixed = TRUE)
  expect_match(out, "<pre>")
  expect_match(out, "<table>")
})

test_that("unknown elements are unwrapped, their text kept", {
  out <- as.character(render_markdown("<section><marquee>keep me</marquee></section>"))
  expect_no_match(out, "marquee")
  expect_no_match(out, "section")
  expect_match(out, "keep me")
})

test_that("images keep src and alt, drop handlers", {
  out <- as.character(render_markdown('<img src="a.png" alt="A" onerror="x()">'))
  expect_match(out, 'src="a.png"', fixed = TRUE)
  expect_match(out, 'alt="A"', fixed = TRUE)
  expect_no_match(out, "onerror")
})

test_that("safe_href keeps web, mail and relative addresses only", {
  expect_equal(safe_href("https://a.b/c"), "https://a.b/c")
  expect_equal(safe_href("mailto:x@y.z"), "mailto:x@y.z")
  expect_equal(safe_href("#section"), "#section")
  expect_equal(safe_href("/path"), "/path")
  expect_null(safe_href("javascript:alert(1)"))
  expect_null(safe_href("data:text/html,x"))
  expect_null(safe_href(NULL))
})

test_that("safe_href strips control characters before checking the scheme", {
  # Browsers strip tab, newline and carriage return from an address before
  # reading its scheme, so "java<tab>script:" reads as "javascript:" to the
  # browser even though the raw text does not match a plain scheme pattern.
  # The check has to strip the same characters first or a hidden control
  # character lets an unsafe scheme through as if it were a relative address.
  expect_null(safe_href("java\tscript:alert(1)"))
  expect_null(safe_href("java\nscript:alert(1)"))
  expect_null(safe_href(" JavaScript:alert(1)"))
  expect_equal(safe_href("https://a.b/c d"), "https://a.b/c d")
  # A browser also drops any other C0 control character (code points
  # 0x00 to 0x20, which includes form feed and vertical tab) from the
  # start and end of an address before reading its scheme.
  expect_null(safe_href("\fjavascript:alert(1)"))
  expect_null(safe_href("\vjavascript:alert(1)"))
})

test_that("an internal link inside markdown keeps its target page id", {
  # phs_text() splices phs_internal_link() anchors into the markdown as
  # inline HTML. The router finds them by data-phs-link-to, so that one
  # data attribute must survive sanitising while every other one is
  # dropped.
  out <- as.character(render_markdown(paste0(
    'See <a href="#" data-phs-link-to="about-data" data-other="x" ',
    'class="phs-internal-link">here</a>.'
  )))
  expect_match(out, 'data-phs-link-to="about-data"', fixed = TRUE)
  expect_no_match(out, "data-other")
})

test_that("a phs_text link piece renders with its target and no script", {
  txt <- phs_text(
    "Definitions are on the ",
    phs_internal_link("about the data", "about-data"),
    " page."
  )
  html <- as.character(htmltools::renderTags(materialise(txt)$ui)$html)
  expect_match(html, 'data-phs-link-to="about-data"', fixed = TRUE)
  expect_match(html, "phs-internal-link")
  expect_no_match(html, "onclick")
})
