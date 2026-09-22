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

# Returns, for each caption slot in the descriptor's UI, whether its server
# gives that slot an output. The expectations stay in the test blocks rather
# than here, because the lint check reads function bodies and cannot see the
# testthat functions or the `session` that testServer() provides.
caption_slots_filled <- function(descriptor) {
  result <- materialise(descriptor)
  ids <- caption_output_ids(result$ui)
  filled <- stats::setNames(logical(length(ids)), ids)
  shiny::testServer(result$server, {
    for (id in ids) {
      # getOutput() errors on an output the server never defined, which is
      # exactly the slot that would stay recalculating in the browser.
      filled[[id]] <<- tryCatch(
        {
          session$getOutput(id) # nolint: object_usage_linter.
          TRUE
        },
        error = function(e) FALSE
      )
    }
  })
  filled
}

caption_frame <- data.frame(year = c(2024, 2025), n = c(10, 20))

test_that("a table opting out of filters still fills its caption slot", {
  filled <- caption_slots_filled(phs_table(caption_frame, filters = NULL))
  expect_length(filled, 1L)
  expect_true(all(filled))
})

test_that("a table using filters fills its caption slot", {
  filled <- caption_slots_filled(phs_table(caption_frame))
  expect_length(filled, 1L)
  expect_true(all(filled))
})

test_that("a chart opting out of filters still fills its caption slot", {
  filled <- caption_slots_filled(phs_chart(
    caption_frame, function(data) plot(data$n),
    alt_text = "Counts by year", filters = NULL
  ))
  expect_length(filled, 1L)
  expect_true(all(filled))
})

test_that("a chart with an empty filter list fills its caption slot", {
  filled <- caption_slots_filled(phs_chart(
    caption_frame, function(data) plot(data$n),
    alt_text = "Counts by year", filters = character(0)
  ))
  expect_length(filled, 1L)
  expect_true(all(filled))
})

test_that("a KPI opting out of filters has no caption slot to fill", {
  filled <- caption_slots_filled(phs_kpi(
    title = "Total", data = caption_frame, column = "n", calc = "sum",
    filters = NULL
  ))
  expect_length(filled, 0L)
})

test_that("a KPI using filters fills its caption slot", {
  filled <- caption_slots_filled(phs_kpi(
    title = "Total", data = caption_frame, column = "n", calc = "sum"
  ))
  expect_length(filled, 1L)
  expect_true(all(filled))
})
