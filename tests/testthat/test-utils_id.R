# test-utils_id.R
# Tests for deterministic content ID generation

test_that("generate_content_id produces correct format", {
  id <- generate_content_id(1, 2, "table", 1)
  expect_equal(id, "pg1-sec2-table1")
})

test_that("generate_content_id without section_index", {
  id <- generate_content_id(3, NULL, "kpi", 2)
  expect_equal(id, "pg3-kpi2")
})

test_that("generate_content_id with defaults", {
  id <- generate_content_id(1)
  expect_equal(id, "pg1-item1")
})

test_that("generate_content_id produces different IDs for different positions", {
  id1 <- generate_content_id(1, 1, "table", 1)
  id2 <- generate_content_id(1, 1, "table", 2)
  id3 <- generate_content_id(1, 2, "table", 1)
  id4 <- generate_content_id(2, 1, "table", 1)

  ids <- c(id1, id2, id3, id4)
  expect_equal(length(unique(ids)), 4)
})

test_that("generate_content_id produces valid HTML IDs", {
  id <- generate_content_id(1, 2, "chart", 3)
  # HTML IDs must start with a letter

  expect_true(grepl("^[a-zA-Z]", id))
  # Only alphanumeric, hyphens, underscores
  expect_true(grepl("^[a-zA-Z][a-zA-Z0-9_-]*$", id))
})

test_that("generate_content_id handles different content types", {
  types <- c("kpi", "table", "chart", "text", "custom", "item")
  ids <- vapply(types, function(t) {
    generate_content_id(1, 1, t, 1)
  }, character(1))

  expect_equal(length(unique(ids)), length(types))
  for (i in seq_along(types)) {
    expect_true(grepl(types[i], ids[i]))
  }
})

test_that("generate_content_id returns character", {
  id <- generate_content_id(1, 1, "table", 1)
  expect_type(id, "character")
  expect_length(id, 1)
})

test_that("generate_content_id is deterministic", {
  id1 <- generate_content_id(2, 3, "chart", 4)
  id2 <- generate_content_id(2, 3, "chart", 4)
  expect_identical(id1, id2)
})
