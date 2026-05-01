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

# =============================================================================
# validate_page_ids
# =============================================================================

# Helper: build a minimal page_result stub for testing
make_page_result <- function(page_id) {
  list(page_id = page_id, ui = NULL, server = NULL)
}

make_topic_result <- function(child_ids) {
  list(
    page_id = NULL,
    child_pages = lapply(child_ids, make_page_result),
    ui = NULL
  )
}

test_that("validate_page_ids accepts valid unique IDs", {
  results <- list(
    make_page_result("home"),
    make_page_result("summary"),
    make_page_result("trends")
  )
  expect_invisible(validate_page_ids(results))
})

test_that("validate_page_ids errors on duplicate page IDs", {
  results <- list(
    make_page_result("home"),
    make_page_result("summary"),
    make_page_result("summary")
  )
  expect_error(
    validate_page_ids(results),
    regexp = "Duplicate page IDs detected.*summary",
    fixed = FALSE
  )
})

test_that("validate_page_ids errors on reserved ID conflict", {
  results <- list(
    make_page_result("home"),
    make_page_result("about-data")
  )
  expect_error(
    validate_page_ids(results),
    regexp = "conflict.*reserved",
    fixed = FALSE
  )
})

test_that("validate_page_ids allows 'data' as a consumer page ID", {
  # PAGE_ID_DATA was renamed from "data" to "about-data" so the bare "data"
  # slug is now free for users (e.g. an interactive data-access page).
  results <- list(
    make_page_result("home"),
    make_page_result("data")
  )
  expect_invisible(validate_page_ids(results))
})

test_that("validate_page_ids allows home ID (reserved but intentional)", {
  results <- list(
    make_page_result("home"),
    make_page_result("summary")
  )
  # home is explicitly excluded from the reserved check
  expect_invisible(validate_page_ids(results))
})

test_that("validate_page_ids checks all reserved compliance IDs", {
  reserved <- c(
    "about", "about-data", "statistics", "metadata",
    "accessibility", "privacy", "cookies", "terms", "contact"
  )
  for (id in reserved) {
    results <- list(make_page_result("home"), make_page_result(id))
    expect_error(
      validate_page_ids(results),
      regexp = id,
      fixed = TRUE,
      label = paste("reserved ID:", id)
    )
  }
})

test_that("validate_page_ids recurses into topic child pages", {
  results <- list(
    make_page_result("home"),
    make_topic_result(c("hospital-activity/admissions", "hospital-activity/outpatient"))
  )
  expect_invisible(validate_page_ids(results))
})

test_that("validate_page_ids detects duplicates inside topic children", {
  results <- list(
    make_topic_result(c("hospital/admissions", "hospital/admissions"))
  )
  expect_error(
    validate_page_ids(results),
    regexp = "Duplicate page IDs detected.*hospital/admissions",
    fixed = FALSE
  )
})

test_that("validate_page_ids detects duplicate between top-level and topic child", {
  results <- list(
    make_page_result("summary"),
    make_topic_result(c("summary"))   # same ID as top-level page
  )
  expect_error(
    validate_page_ids(results),
    regexp = "Duplicate page IDs detected.*summary",
    fixed = FALSE
  )
})

test_that("validate_page_ids returns IDs invisibly on success", {
  results <- list(
    make_page_result("home"),
    make_page_result("summary")
  )
  out <- validate_page_ids(results)
  expect_type(out, "character")
  expect_setequal(out, c("home", "summary"))
})


# ==============================================================================
# generate_form_id
# ==============================================================================

test_that("generate_form_id converts label to snake_case", {
  expect_equal(generate_form_id("Product Title"), "product_title")
  expect_equal(generate_form_id("Contact Email Address"), "contact_email_address")
})

test_that("generate_form_id strips special characters", {
  expect_equal(generate_form_id("What's your name?"), "whats_your_name")
  expect_equal(generate_form_id("Field (optional)"), "field_optional")
})

test_that("generate_form_id collapses multiple spaces/underscores", {
  expect_equal(generate_form_id("Too   many   spaces"), "too_many_spaces")
})
