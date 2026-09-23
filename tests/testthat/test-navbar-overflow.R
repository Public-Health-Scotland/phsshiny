# The navbar row cannot wrap, so phs-navbar.js measures the page links and
# gives the whole navbar its collapsed presentation, the menu button and the
# menu, as soon as they do not fit. The decision is one function taking item
# widths and the room available, which these tests call directly. They
# protect the rule a reader sees, that the row stays a row only while every
# link in it fits, so no link is ever left out of a row that is still shown.

navbar_js <- function() {
  path <- system.file("www", "js", "phs-navbar.js", package = "phsshiny")
  if (!nzchar(path)) path <- "../../inst/www/js/phs-navbar.js"
  path
}

# The module is written for a browser. These stand-ins are enough for it to
# reach the line that publishes the measuring function, and its own safety
# net swallows whatever it asks for afterwards that is not here.
fit_context <- function() {
  ctx <- V8::v8()
  ctx$eval("
    var window = globalThis;
    var document = {
      addEventListener: function () {},
      querySelector: function () { return null; },
      querySelectorAll: function () { return []; },
      getElementById: function () { return null; },
      readyState: 'complete'
    };
    var console = { error: function () {} };
  ")
  ctx$source(navbar_js())
  ctx
}

# I() keeps a one-element vector an array on the way into JavaScript, where
# it would otherwise arrive as a bare number with no length to walk.
items_fit <- function(ctx, widths, available) {
  ctx$call("phsNavbarFit.itemsFit", I(as.numeric(widths)), available)
}

test_that("the measuring function is reachable outside a browser", {
  skip_if_not_installed("V8")
  skip_if_not(file.exists(navbar_js()), "phs-navbar.js not found")
  ctx <- fit_context()
  expect_identical(ctx$eval("typeof phsNavbarFit.itemsFit"), "function")
})

test_that("a row with room to spare fits", {
  skip_if_not_installed("V8")
  skip_if_not(file.exists(navbar_js()), "phs-navbar.js not found")
  ctx <- fit_context()
  expect_true(items_fit(ctx, c(100, 100, 100), 400))
  # A row filled exactly to the edge still fits. A strictly-greater test is
  # what keeps the navbar a row over a width it occupies perfectly.
  expect_true(items_fit(ctx, c(100, 100, 100), 300))
})

test_that("one item past the room is enough to not fit", {
  skip_if_not_installed("V8")
  skip_if_not(file.exists(navbar_js()), "phs-navbar.js not found")
  ctx <- fit_context()
  # Room for two of these three.
  expect_false(items_fit(ctx, c(100, 100, 100), 250))
  # A single pixel over is over. Nothing is dropped to make the rest fit,
  # so the answer turns on the whole row rather than on any one item.
  expect_false(items_fit(ctx, c(100, 100, 100), 299))
})

test_that("no room and no items are both answered", {
  skip_if_not_installed("V8")
  skip_if_not(file.exists(navbar_js()), "phs-navbar.js not found")
  ctx <- fit_context()
  expect_false(items_fit(ctx, c(100, 100), 0))
  # Negative room happens when the More menu alone is wider than the space,
  # and must not be read as room for the first item.
  expect_false(items_fit(ctx, c(100), -50))
  expect_true(items_fit(ctx, numeric(0), 500))
})
