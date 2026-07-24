# Tests for materialise.phs_kpi() rendering (consolidated trend API).

render_kpi <- function(k) as.character(materialise(k)$ui)

test_that("icon chip renders only when an icon is supplied", {
  expect_false(grepl("phs-kpi-icon", render_kpi(phs_kpi(title = "A", value = 1))))
  expect_true(grepl("phs-kpi-icon", render_kpi(phs_kpi(title = "A", value = 1, icon = "activity"))))
})

test_that("card uses the new anatomy classes", {
  html <- render_kpi(phs_kpi(title = "A", value = 1, subtitle = "ctx", tag = "src"))
  expect_true(grepl("phs-kpi-card", html))
  expect_true(grepl("phs-kpi-head", html))
  expect_true(grepl("phs-kpi-title", html))
  expect_true(grepl("phs-kpi-figure", html))
  expect_true(grepl("phs-kpi-value", html))
  expect_true(grepl("phs-kpi-subtitle", html))
  expect_true(grepl("phs-kpi-tag", html))
})

test_that("pill colour follows trend_val, not the arrow direction", {
  # value 10 > baseline 8 gives an up direction
  up_bad <- render_kpi(phs_kpi(title = "Waits", value = 10, trend = 8, trend_val = "negative"))
  expect_true(grepl("phs-kpi-pill--bad", up_bad))
  up_good <- render_kpi(phs_kpi(title = "Uptake", value = 10, trend = 8, trend_val = "positive"))
  expect_true(grepl("phs-kpi-pill--good", up_good))
  # value 6 < baseline 8 gives a down direction, negative valence makes it good
  down_good <- render_kpi(phs_kpi(title = "Waits", value = 6, trend = 8, trend_val = "negative"))
  expect_true(grepl("phs-kpi-pill--good", down_good))
})

test_that("neutral pill has no arrow and signs its value so direction survives", {
  html <- render_kpi(phs_kpi(title = "Vol", value = 10, trend = 8, trend_val = "neutral"))
  expect_true(grepl("phs-kpi-pill--neutral", html))
  expect_false(grepl("bi-arrow-up|bi-arrow-down", html))
  expect_true(grepl("\\+2", html))  # signed, since no arrow carries direction
})

test_that("no trend gives no pill", {
  expect_false(grepl("phs-kpi-pill", render_kpi(phs_kpi(title = "Count", value = 14))))
})

test_that("a string trend renders verbatim and honours valence for colour", {
  html <- render_kpi(phs_kpi(title = "Cases", value = 100, trend = "+5%", trend_val = "negative"))
  expect_true(grepl("phs-kpi-pill--bad", html))          # up + negative = bad
  expect_true(grepl("bi-arrow-up", html))
  expect_true(grepl("\\+5%", html))                      # shown as written
})

test_that("a numeric trend computes the change and appends the label", {
  html <- render_kpi(phs_kpi(title = "Perf", value = 0.712, format = "percent",
                             trend = 0.95, trend_label = "vs 95% standard",
                             trend_val = "positive"))
  expect_true(grepl("vs 95% standard", html))
  expect_true(grepl("23.8 pts", html))                   # |0.712 - 0.95| * 100
  expect_true(grepl("phs-kpi-pill--bad", html))          # down + positive = bad
})

test_that("card is a labelled group and the pill conveys direction as words", {
  html <- render_kpi(phs_kpi(title = "Waits", value = 10, trend = 8, trend_val = "negative"))
  expect_true(grepl('role="group"', html))
  expect_true(grepl('aria-label="KPI: Waits"', html, fixed = TRUE))
  expect_true(grepl('visually-hidden">Up', html))        # direction as text
})

test_that("all-KPI section wraps cards in the KPI grid, not the grey strip", {
  sec <- phs_section("KPIs", phs_kpi(title = "A", value = 1), phs_kpi(title = "B", value = 2))
  html <- as.character(materialise(sec)$ui)
  expect_true(grepl("phs-kpi-grid", html))
  expect_false(grepl("phs-kpi-strip", html))
})

test_that("a mixed section keeps the generic section layout", {
  sec <- phs_section("Mixed", phs_kpi(title = "A", value = 1), phs_text("Hello"))
  html <- as.character(materialise(sec)$ui)
  expect_true(grepl("phs-section__layout", html))
  expect_false(grepl("phs-kpi-grid", html))
})


test_that("a data-driven KPI with controls renders its panel", {
  panel <- phs_control_panel(
    phs_filter_select(id = "b", column = "b", label = "B", choices = c("x", "y"))
  )
  kpi <- phs_kpi(
    data.frame(b = c("x", "y"), n = 1:2), column = "n", calc = "sum",
    title = "Filtered", controls = panel
  )
  html <- render_kpi(kpi)
  expect_true(grepl("phs-kpi-with-panel", html))
  expect_true(grepl("phs-control", html))
})

test_that("median is a usable aggregation for a data-driven KPI", {
  kpi <- phs_kpi(data.frame(n = c(1, 2, 9)), column = "n", calc = "median",
                 title = "Median")
  # The card renders a text output slot - the value is computed server-side.
  expect_true(grepl("phs-kpi-value", render_kpi(kpi)))
  # The aggregation core returns the median.
  expect_equal(aggregate_column(data.frame(n = c(1, 2, 9)), "n", "median"), 2)
})
