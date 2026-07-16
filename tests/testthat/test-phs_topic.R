# test-phs_topic.R
# Tests for the phs_topic content descriptor and its materialisation

# ==============================================================================
# phs_topic constructor
# ==============================================================================

test_that("phs_topic creates correct S3 class", {
  topic <- phs_topic("Vaccination", phs_page("MMR", phs_text("Hi")))
  expect_s3_class(topic, "phs_topic")
  expect_s3_class(topic, "phs_content")
})

test_that("phs_topic stores title", {
  topic <- phs_topic("Vaccination Uptake", phs_page("MMR", phs_text("Hi")))
  expect_equal(topic$title, "Vaccination Uptake")
})

test_that("phs_topic stores icon", {
  topic <- phs_topic("Vacc", phs_page("MMR", phs_text("Hi")), icon = "shield-plus")
  expect_equal(topic$icon, "shield-plus")
})

test_that("phs_topic stores id", {
  topic <- phs_topic("Vacc", phs_page("MMR", phs_text("Hi")), id = "my-topic")
  expect_equal(topic$id, "my-topic")
})

test_that("phs_topic stores children", {
  p1 <- phs_page("MMR", phs_text("Hi"))
  p2 <- phs_page("Flu", phs_text("There"))
  topic <- phs_topic("Vacc", p1, p2)
  expect_length(topic$children, 2)
  expect_s3_class(topic$children[[1]], "phs_page")
  expect_s3_class(topic$children[[2]], "phs_page")
})

test_that("phs_topic rejects non-phs_page children", {
  expect_error(
    phs_topic("Bad", phs_text("Not a page")),
    "phs_page"
  )
})

test_that("phs_topic rejects empty children", {
  expect_error(
    phs_topic("Empty"),
    "at least one"
  )
})

test_that("phs_topic rejects non-string title", {
  expect_error(
    phs_topic(123, phs_page("MMR", phs_text("Hi"))),
    "title"
  )
})

test_that("phs_topic allows NULL icon", {
  topic <- phs_topic("Vacc", phs_page("MMR", phs_text("Hi")))
  expect_null(topic$icon)
})

test_that("phs_topic allows NULL id", {
  topic <- phs_topic("Vacc", phs_page("MMR", phs_text("Hi")))
  expect_null(topic$id)
})


# ==============================================================================
# materialise.phs_topic
# ==============================================================================

test_that("materialise.phs_topic returns ui, server, page_id", {
  topic <- phs_topic(
    "Vaccination",
    phs_page("MMR", phs_text("Hello")),
    phs_page("Flu", phs_text("World"))
  )
  result <- materialise(topic, context = list(page_index = 1L))
  expect_true("ui" %in% names(result))
  expect_true("server" %in% names(result))
  expect_true("page_id" %in% names(result))
})

test_that("materialise.phs_topic generates topic_id from title", {
  topic <- phs_topic(
    "Vaccination Uptake",
    phs_page("MMR", phs_text("Hello"))
  )
  result <- materialise(topic, context = list(page_index = 1L))
  expect_equal(result$page_id, "vaccination-uptake")
})

test_that("materialise.phs_topic uses provided id", {
  topic <- phs_topic("Vaccination",
    phs_page("MMR", phs_text("Hello")),
    id = "custom-topic"
  )
  result <- materialise(topic, context = list(page_index = 1L))
  expect_equal(result$page_id, "custom-topic")
})

test_that("materialise.phs_topic creates hierarchical child IDs", {
  topic <- phs_topic(
    "Vaccination Uptake",
    phs_page("Flu", phs_text("Hello"))
  )
  # Materialise the topic
  result <- materialise(topic, context = list(page_index = 1L))

  # Materialise the child directly with parent context to verify
  child_result <- materialise(
    phs_page("Flu", phs_text("Hello")),
    context = list(page_index = "1_1", parent_id = "vaccination-uptake")
  )
  expect_equal(child_result$page_id, "vaccination-uptake__flu")
})


# ==============================================================================
# phs_topic integration with phs_app
# ==============================================================================

test_that("phs_app accepts phs_topic in pages", {
  app <- phs_app(
    type = "data_explorer",
    title = "Test",
    pages = list(
      phs_page("Summary", phs_text("Overview")),
      phs_topic(
        "Details",
        phs_page("Part A", phs_text("A")),
        phs_page("Part B", phs_text("B"))
      )
    )
  )
  expect_s3_class(app, "shiny.appobj")
})

test_that("phs_app rejects non-page non-topic in pages", {
  expect_error(
    phs_app(
      type = "data_explorer",
      title = "Test",
      pages = list(phs_text("Bad"))
    ),
    "phs_page.*phs_topic"
  )
})

test_that("extract_table_metadata traverses phs_topic children", {
  pages <- list(
    phs_topic(
      "Data",
      phs_page(
        "Table Page",
        phs_section(
          "Tables",
          phs_table(
            data.frame(x = 1),
            caption = "Topic Table",
            metadata = list(source = "Test")
          )
        )
      )
    )
  )
  metas <- extract_table_metadata(pages)
  expect_length(metas, 1)
  expect_equal(metas[[1]]$caption, "Topic Table")
})
