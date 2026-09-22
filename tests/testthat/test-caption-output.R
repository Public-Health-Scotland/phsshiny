# Every caption slot a component puts on the page is given a value by its
# server, whatever the component's filters setting. Shiny marks each output
# as recalculating until its first value arrives, and the busy-state script
# keeps a card busy while any visible output in it carries that mark. A slot
# the server never fills therefore leaves its card showing the busy bar, and
# announcing itself as busy to assistive technology, for the whole session.

caption_output_ids <- function(ui) {
  html <- as.character(htmltools::renderTags(ui)$html)
  ids <- regmatches(html, gregexpr('id="[^"]*_caption"', html))[[1]]
  sub('^id="(.*)"$', "\\1", ids)
}

expect_captions_filled <- function(descriptor) {
  result <- materialise(descriptor)
  ids <- caption_output_ids(result$ui)
  shiny::testServer(result$server, {
    for (id in ids) {
      # getOutput() errors on an output the server never defined, which is
      # exactly the slot that would stay recalculating in the browser.
      expect_no_error(session$getOutput(id))
    }
  })
  invisible(ids)
}

caption_frame <- data.frame(year = c(2024, 2025), n = c(10, 20))

test_that("a table opting out of filters still fills its caption slot", {
  ids <- expect_captions_filled(phs_table(caption_frame, filters = NULL))
  expect_length(ids, 1L)
})

test_that("a table using filters fills its caption slot", {
  ids <- expect_captions_filled(phs_table(caption_frame))
  expect_length(ids, 1L)
})

test_that("a chart opting out of filters still fills its caption slot", {
  ids <- expect_captions_filled(phs_chart(
    caption_frame, function(data) plot(data$n),
    alt_text = "Counts by year", filters = NULL
  ))
  expect_length(ids, 1L)
})

test_that("a chart with an empty filter list fills its caption slot", {
  ids <- expect_captions_filled(phs_chart(
    caption_frame, function(data) plot(data$n),
    alt_text = "Counts by year", filters = character(0)
  ))
  expect_length(ids, 1L)
})

test_that("a KPI opting out of filters has no caption slot to fill", {
  ids <- expect_captions_filled(phs_kpi(
    title = "Total", data = caption_frame, column = "n", calc = "sum",
    filters = NULL
  ))
  expect_length(ids, 0L)
})

test_that("a KPI using filters fills its caption slot", {
  ids <- expect_captions_filled(phs_kpi(
    title = "Total", data = caption_frame, column = "n", calc = "sum"
  ))
  expect_length(ids, 1L)
})
