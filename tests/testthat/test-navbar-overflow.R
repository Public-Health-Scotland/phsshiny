# The navbar row cannot wrap, so phs-navbar.js decides which page links fit
# and moves the rest into the More menu. The decision is one function taking
# item widths and the room available, which these tests call directly. What
# they protect is the rule a reader sees: the links that fit stay in reading
# order, and the first one that does not take every link after it with it.

navbar_js <- function() {
  path <- system.file("www", "js", "phs-navbar.js", package = "phsshiny")
  if (!nzchar(path)) path <- "../../inst/www/js/phs-navbar.js"
  path
}

# The module is written for a browser. These stand-ins are enough for it to
# reach the line that publishes the measuring function, and its own safety
# net swallows whatever it asks for afterwards that is not here.
overflow_context <- function() {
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
first_overflow_index <- function(ctx, widths, available) {
  ctx$call(
    "phsNavbarOverflow.firstOverflowIndex",
    I(as.numeric(widths)),
    available
  )
}

test_that("the measuring function is reachable outside a browser", {
  skip_if_not_installed("V8")
  skip_if_not(file.exists(navbar_js()), "phs-navbar.js not found")
  ctx <- overflow_context()
  expect_identical(ctx$eval("typeof phsNavbarOverflow.firstOverflowIndex"), "function")
})

test_that("nothing overflows when every item fits the room", {
  skip_if_not_installed("V8")
  skip_if_not(file.exists(navbar_js()), "phs-navbar.js not found")
  ctx <- overflow_context()
  expect_identical(first_overflow_index(ctx, c(100, 100, 100), 400), 3L)
  # A row filled exactly to the edge still fits. A strictly-greater test is
  # what makes the last item stay rather than move into the menu over a
  # width it occupies perfectly.
  expect_identical(first_overflow_index(ctx, c(100, 100, 100), 300), 3L)
})

test_that("the first item past the room takes the rest with it", {
  skip_if_not_installed("V8")
  skip_if_not(file.exists(navbar_js()), "phs-navbar.js not found")
  ctx <- overflow_context()
  # Room for two of these three, so the third is where the overflow starts.
  expect_identical(first_overflow_index(ctx, c(100, 100, 100), 250), 2L)
  # A narrow item after a wide one does not jump the queue, because the row
  # must keep its reading order rather than fill its gaps.
  expect_identical(first_overflow_index(ctx, c(100, 400, 10), 150), 1L)
})

test_that("no room and no items are both answered", {
  skip_if_not_installed("V8")
  skip_if_not(file.exists(navbar_js()), "phs-navbar.js not found")
  ctx <- overflow_context()
  expect_identical(first_overflow_index(ctx, c(100, 100), 0), 0L)
  # Negative room happens when the More menu alone is wider than the space,
  # and must not be read as room for the first item.
  expect_identical(first_overflow_index(ctx, c(100), -50), 0L)
  expect_identical(first_overflow_index(ctx, numeric(0), 500), 0L)
})
