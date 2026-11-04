# Tests for phs_kpi() (consolidated trend API) and its trend/pill helpers.

# ---- helpers -----------------------------------------------------------------

test_that("direction_from_delta classifies the sign of a change", {
  expect_equal(direction_from_delta(3.8), "up")
  expect_equal(direction_from_delta(-3.8), "down")
  expect_equal(direction_from_delta(0), "neutral")
  expect_equal(direction_from_delta(NA_real_), "neutral")
  expect_equal(direction_from_delta(NULL), "neutral")
})

test_that("resolve_pill_sentiment maps the full direction x valence table", {
  # positive valence means an increase is good
  expect_equal(resolve_pill_sentiment("up", "positive"), "good")
  expect_equal(resolve_pill_sentiment("down", "positive"), "bad")
  # negative valence means an increase is bad
  expect_equal(resolve_pill_sentiment("up", "negative"), "bad")
  expect_equal(resolve_pill_sentiment("down", "negative"), "good")
  # neutral valence or a flat direction is always neutral
  expect_equal(resolve_pill_sentiment("up", "neutral"), "neutral")
  expect_equal(resolve_pill_sentiment("neutral", "positive"), "neutral")
})

test_that("build_pill_text uses percentage points for percent, magnitude only", {
  # the arrow (not the sign) carries direction, so magnitude is positive
  expect_equal(build_pill_text(0.038, "percent", "vs target"), "3.8 pts vs target")
  expect_equal(build_pill_text(-0.038, "percent", "vs target"), "3.8 pts vs target")
  expect_equal(build_pill_text(1234, "number", "vs last year"), "1,234 vs last year")
  expect_equal(build_pill_text(1234, "number", NULL), "1,234")
})

# ---- unified build_kpi_trend -------------------------------------------------

test_that("build_kpi_trend computes the change for a numeric trend baseline", {
  tr <- build_kpi_trend(10, 8, "vs baseline", "negative", "number")
  expect_equal(tr$direction, "up") # 10 > 8
  expect_equal(tr$sentiment, "bad") # up + negative = bad
  expect_equal(tr$text, "2 vs baseline")
})

test_that("build_kpi_trend shows a string trend verbatim with a signed arrow", {
  tr <- build_kpi_trend(NULL, "-0.2 days", NULL, "negative", "none")
  expect_equal(tr$direction, "down") # explicit leading minus
  expect_equal(tr$sentiment, "good") # down + negative = good
  expect_equal(tr$text, "-0.2 days") # shown as written
})

test_that("build_kpi_trend gives a string with no leading sign a neutral direction", {
  tr <- build_kpi_trend(NULL, "stable", NULL, "positive", "none")
  expect_equal(tr$direction, "neutral")
  expect_equal(tr$sentiment, "neutral")
})

test_that("build_kpi_trend returns NULL when there is nothing to show", {
  expect_null(build_kpi_trend(10, NULL)) # no trend
  expect_null(build_kpi_trend(NA_real_, 8)) # non-finite value
  expect_null(build_kpi_trend(NULL, 8)) # numeric trend, no value
})

# ---- constructor -------------------------------------------------------------

test_that("phs_kpi stores the consolidated trend slots", {
  k <- phs_kpi(
    title = "MMR uptake", value = 0.942, format = "percent",
    trend = 0.92, trend_label = "vs last year",
    trend_val = "positive", tag = "Scotland 2024/25"
  )
  expect_s3_class(k, "phs_kpi")
  expect_equal(k$trend, 0.92)
  expect_equal(k$trend_label, "vs last year")
  expect_equal(k$trend_val, "positive")
  expect_equal(k$tag, "Scotland 2024/25")
})

test_that("trend_val defaults to neutral and is validated", {
  expect_equal(phs_kpi(title = "X", value = 1)$trend_val, "neutral")
  expect_error(phs_kpi(title = "X", value = 1, trend_val = "good"), "trend_val")
})

test_that("the removed arguments error (clean break, no shim)", {
  expect_error(phs_kpi(title = "X", value = 1, valence = "negative"), "unused argument")
  expect_error(phs_kpi(title = "X", value = 1, comparison = 8), "unused argument")
  expect_error(phs_kpi(title = "X", value = 1, trend_direction = "up"), "unused argument")
})

test_that("trend accepts a single number or a single string", {
  expect_silent(phs_kpi(title = "X", value = 10, trend = 8))
  expect_silent(phs_kpi(title = "X", value = 10, trend = "+5%"))
  expect_error(phs_kpi(title = "X", value = 10, trend = c(1, 2)), "trend")
  expect_error(phs_kpi(title = "X", value = 10, trend = TRUE), "trend")
})

test_that("a numeric trend requires a numeric value", {
  expect_silent(phs_kpi(title = "X", value = 0.712, format = "percent", trend = 0.95))
  expect_error(phs_kpi(title = "X", value = "71.2%", trend = 0.95), "numeric `value`")
  # a string trend has no such constraint
  expect_silent(phs_kpi(title = "X", value = "71.2%", trend = "+1.2 pts"))
})

test_that("tag and trend_label must be strings", {
  expect_error(phs_kpi(title = "X", value = 1, tag = 42), "tag")
  expect_error(phs_kpi(title = "X", value = 1, trend_label = 42), "trend_label")
})

test_that("a KPI card stops growing at 440px", {
  # A card wider than this leaves its icon so far from its title that the
  # two no longer read as one. The wrapper that adds an inline panel caps
  # at the same width so the panel and the card it joins stay flush.
  lines <- readLines(file.path(scss_path(), "components", "_kpi.scss"), warn = FALSE)
  expect_true(any(grepl("^\\$phs-kpi-card-max: 27\\.5rem;", lines)))
  kpi <- audit_rules(lines)
  for (selector in c(".phs-kpi-card", ".phs-kpi-with-panel")) {
    expect_match(
      rule_body(kpi, selector), "max-width: $phs-kpi-card-max",
      fixed = TRUE, label = selector
    )
  }
})

test_that("a short row of KPI cards keeps its cards together", {
  # Capping only the card would leave a wide gap after each card in a row
  # of two or three, because the grid tracks keep growing. The grid caps
  # its own width by card count so the 16px gap is all that separates them.
  kpi <- readLines(file.path(scss_path(), "components", "_kpi.scss"), warn = FALSE)
  expect_true(any(grepl(
    ".phs-kpi-grid:has(> :nth-child(#{$n}):last-child)", kpi,
    fixed = TRUE
  )))
})
