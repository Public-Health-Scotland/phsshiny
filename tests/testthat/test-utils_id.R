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

# Helper: build a minimal page_result stand-in for testing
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
  # PAGE_ID_DATA reserves the id "about-data", not the plain "data" slug,
  # which leaves "data" free for a producer to use on their own page
  # (e.g. an interactive data-access page).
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

test_that("generate_form_id returns a non-empty fallback for empty slugs", {
  # An all-punctuation label slugifies to "" -- we need a non-empty id so
  # downstream `paste0(prefix, id)` keys don't collapse onto the same key.
  expect_equal(generate_form_id("???"), "input")
  expect_equal(generate_form_id("---"), "input")
})


# ============================================================================
# resolve_descriptor_id() - resolver used by every filter / switch constructor
# ============================================================================

test_that("resolve_descriptor_id returns explicit id when provided", {
  expect_equal(resolve_descriptor_id("my_filter", "Some Label"), "my_filter")
})

test_that("resolve_descriptor_id auto-generates from label when id is NULL", {
  expect_equal(resolve_descriptor_id(NULL, "Health Board"), "health_board")
  expect_equal(resolve_descriptor_id(NULL, "Year"), "year")
})

test_that("resolve_descriptor_id errors when both id and label are unusable", {
  expect_error(resolve_descriptor_id(NULL, ""), "Cannot auto-generate")
  expect_error(resolve_descriptor_id(NULL, NULL), "Cannot auto-generate")
})

test_that("resolve_descriptor_id validates explicit ids as strings", {
  expect_error(resolve_descriptor_id(42, "Label"), "id")
  expect_error(resolve_descriptor_id(c("a", "b"), "Label"), "id")
})


# ============================================================================
# validate_descriptor_ids() - panel-scope uniqueness check
# ============================================================================

test_that("validate_descriptor_ids accepts unique ids", {
  d <- list(list(id = "a"), list(id = "b"), list(id = "c"))
  expect_silent(validate_descriptor_ids(d))
})

test_that("validate_descriptor_ids errors on duplicates with a clear message", {
  d <- list(list(id = "year"), list(id = "year"))
  expect_error(validate_descriptor_ids(d), "Duplicate descriptor ids")
  expect_error(validate_descriptor_ids(d), '"year"')
})

test_that("validate_descriptor_ids ignores empty / NULL ids", {
  # Non-filter children (raw HTML, NULLs) may end up in the list with
  # missing ids - the check shouldn't flag those as colliding.
  d <- list(list(id = "a"), list(), list(id = NULL))
  expect_silent(validate_descriptor_ids(d))
})


# ============================================================================
# Filter / switch constructors auto-generate ids when id is NULL
# ============================================================================

test_that("phs_filter_select auto-generates id from label", {
  f <- phs_filter_select(column = "Board", label = "Health Board",
                          choices = c("A", "B"))
  expect_equal(f$id, "health_board")
})

test_that("phs_filter_select accepts an explicit id and trusts it", {
  f <- phs_filter_select("custom_id", column = "Board", label = "Health Board",
                          choices = c("A", "B"))
  expect_equal(f$id, "custom_id")
})

test_that("phs_filter_range auto-generates id from label", {
  f <- phs_filter_range(column = "Year", label = "Year", min = 2020, max = 2024)
  expect_equal(f$id, "year")
})

test_that("phs_filter_range_date auto-generates id from label", {
  f <- phs_filter_range_date(column = "Date", label = "Admission Date",
                              start = "2020-01-01", end = "2024-12-31")
  expect_equal(f$id, "admission_date")
})

test_that("phs_filter_select_scoped auto-generates id from label", {
  records <- data.frame(hb_name = c("NHS Lothian", "NHS GGC"),
                        stringsAsFactors = FALSE)
  f <- phs_filter_select_scoped(
    label = "Geography",
    data  = records,
    levels = c("Health Board" = "hb_name")
  )
  expect_equal(f$id, "geography")
})

test_that("phs_switch auto-generates id from label", {
  s <- phs_switch(label = "Metric", choices = c("Count", "Rate"))
  expect_equal(s$id, "metric")
})

test_that("phs_filter_custom auto-generates id from label", {
  f <- phs_filter_custom(
    label = "Custom Logic",
    ui = function(ns) shiny::checkboxInput(ns("flag"), "Flag"),
    filter_func = function(df, v) df
  )
  expect_equal(f$id, "custom_logic")
})


# ============================================================================
# Control panel materialise: catches id collisions across siblings
# ============================================================================

test_that("phs_control_panel materialise errors on duplicate descriptor ids", {
  # Two filters share the same label -> same auto-generated id
  panel <- phs_control_panel(
    phs_filter_select(column = "A", label = "Year",
                       choices = c("2020", "2021")),
    phs_filter_select(column = "B", label = "Year",
                       choices = c("2022", "2023"))
  )
  expect_error(
    materialise(panel, ns = shiny::NS("p"),
                context = list(page_id = "p", scope = "page")),
    "Duplicate descriptor ids"
  )
})

test_that("phs_control_panel materialise accepts a mixed-id panel", {
  panel <- phs_control_panel(
    phs_filter_select(column = "A", label = "Health Board",
                       choices = c("Lothian", "GGC")),
    phs_switch(label = "Metric", choices = c("Count", "Rate"))
  )
  expect_silent(materialise(panel, ns = shiny::NS("p"),
                            context = list(page_id = "p", scope = "page")))
})


# ============================================================================
# nav_slug() - non-empty fallback
# ============================================================================

test_that("nav_slug never returns an empty string", {
  # A title made up entirely of symbols, with no ordinary letters or
  # digits, would otherwise produce "", yielding shiny::NS(""),
  # id="main-content-", and an empty key in the route registry.
  # generate_form_id() already has this fallback.
  expect_equal(phsshiny:::nav_slug("→"), "page")
  expect_equal(phsshiny:::nav_slug("---"), "page")
  expect_equal(phsshiny:::nav_slug(""), "page")
  expect_equal(phsshiny:::nav_slug("Summary"), "summary")
})
