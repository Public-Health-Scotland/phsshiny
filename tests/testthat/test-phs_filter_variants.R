# Tests for the select-filter family variants and the renamed date-range:
#   - phs_filter_select_tree   (hierarchical)
#   - phs_filter_select_search (type-ahead)
#   - phs_filter_range_date    (date range)
# and their form-input mirrors. Also covers the .flat_choice_leaves helper
# and the chevron-rendering rules that distinguish single-select group
# headings from multi-select branches.

# ---------------------------------------------------------------------------
# Shared fixtures
# ---------------------------------------------------------------------------

tree_choices <- list(
  Scotland = list(
    phs_tree_group("Health Boards", "NHS Lothian", "NHS GGC"),
    phs_tree_group("HSCPs",         "Edinburgh", "Glasgow City")
  )
)


# ---------------------------------------------------------------------------
# phs_filter_select_tree
# ---------------------------------------------------------------------------

test_that("phs_filter_select_tree constructs a hierarchical descriptor", {
  x <- phs_filter_select_tree(
    "geo", "area_id", "Geography",
    choices = tree_choices, multiple = TRUE
  )
  expect_s3_class(x, "phs_filter_select_tree")
  expect_s3_class(x, "phs_input_select_tree")
  expect_s3_class(x, "phs_filter_select")
  expect_s3_class(x, "phs_filter")
  expect_true(x$multiple)
})

test_that("phs_filter_select_tree rejects flat choices", {
  expect_error(
    phs_filter_select_tree("x", "x", "x", choices = c("a", "b")),
    "hierarchical"
  )
})

test_that("phs_filter_select_tree requires choices or data", {
  expect_error(
    phs_filter_select_tree("x", "x", "x"),
    "choices.*data"
  )
})

test_that("phs_filter_select_tree exposes tree-only parameters", {
  x <- phs_filter_select_tree(
    "geo", "area_id", "Geography",
    choices = tree_choices, multiple = TRUE,
    expand_level = 2L, max_select = 4L, multi_level = TRUE
  )
  expect_equal(x$expand_level, 2L)
  expect_equal(x$max_select, 4L)
  expect_true(x$multi_level)
})

test_that("phs_filter_select_tree default `selected` is the flat leaf list", {
  # The JS binding reads `input[[fid]]` as a flat array of checked leaf
  # checkboxes, so the descriptor's default must match that shape for
  # reset / clear to restore the no-filter state.
  x <- phs_filter_select_tree(
    "geo", "area", "Geography",
    choices = list(
      "Region A" = list("Practice 1", "Practice 2"),
      "Region B" = list("Practice 3")
    ),
    multiple = TRUE
  )
  expect_type(x$selected, "character")
  expect_setequal(x$selected, c("Practice 1", "Practice 2", "Practice 3"))
})

test_that("phs_filter_select_tree handles phs_tree_group entries in defaults", {
  x <- phs_filter_select_tree(
    "geo", "area", "Geography",
    choices = tree_choices, multiple = TRUE
  )
  # phs_tree_group children are leaves at the same depth as the heading;
  # the default should include every leaf, not the group labels.
  expect_setequal(
    x$selected,
    c("NHS Lothian", "NHS GGC", "Edinburgh", "Glasgow City")
  )
})

test_that("phs_filter_select_tree materialises cleanly", {
  out <- materialise(phs_filter_select_tree(
    "geo", "area_id", "Geography",
    choices = tree_choices, multiple = TRUE
  ))
  expect_true(!is.null(out$ui))
  expect_true(is.function(out$server))
})


# ---------------------------------------------------------------------------
# phs_filter_select_search
# ---------------------------------------------------------------------------

test_that("phs_filter_select_search constructs a type-ahead descriptor", {
  x <- phs_filter_select_search(
    "area", "area", "Area",
    choices = c("Edinburgh", "Glasgow", "Aberdeen"),
    show_group_labels = TRUE,
    min_chars = 2, max_results = 25
  )
  expect_s3_class(x, "phs_filter_select_search")
  expect_s3_class(x, "phs_input_select_search")
  expect_s3_class(x, "phs_filter_select")
  expect_true(x$search)
  expect_true(x$show_group_labels)
  expect_equal(x$min_chars, 2L)
  expect_equal(x$max_results, 25L)
})

test_that("phs_filter_select_search accepts grouped choices", {
  grouped <- list(
    "Health Board" = c("NHS Lothian", "NHS GGC"),
    "HSCP"         = c("Edinburgh", "Glasgow City")
  )
  x <- phs_filter_select_search(
    "area", "area", "Area", choices = grouped
  )
  expect_equal(x$choices, grouped)
})

test_that("phs_filter_select_search rejects tree-shape choices", {
  expect_error(
    phs_filter_select_search(
      "area", "area", "Area", choices = tree_choices
    ),
    "tree"
  )
})

test_that("phs_filter_select_search single-select default is the first flat leaf", {
  # Single-select on grouped choices used to set selected to the first
  # inner list element; the flat-leaves fix returns a scalar.
  x <- phs_filter_select_search(
    "area", "area", "Area",
    choices = list(
      "Health Board" = c("NHS Lothian", "NHS GGC"),
      "HSCP"         = c("Edinburgh")
    ),
    multiple = FALSE
  )
  expect_type(x$selected, "character")
  expect_length(x$selected, 1L)
  expect_equal(x$selected, "NHS Lothian")
})

test_that("phs_filter_select_search materialises cleanly", {
  out <- materialise(phs_filter_select_search(
    "area", "area", "Area",
    choices = c("Edinburgh", "Glasgow")
  ))
  expect_true(!is.null(out$ui))
  expect_true(is.function(out$server))
})


# ---------------------------------------------------------------------------
# phs_filter_range_date
# ---------------------------------------------------------------------------

test_that("phs_filter_range_date creates a valid descriptor", {
  x <- phs_filter_range_date(
    "dates", "date", "Date range",
    start = "2020-01-01", end = "2024-12-31"
  )
  expect_s3_class(x, "phs_filter_range_date")
  expect_s3_class(x, "phs_input_range_date")
  expect_s3_class(x, "phs_filter")
  expect_equal(as.character(x$start), "2020-01-01")
  expect_equal(as.character(x$end), "2024-12-31")
})

test_that("phs_filter_range_date materialises cleanly", {
  out <- materialise(phs_filter_range_date(
    "dates", "date", "Date range",
    start = "2020-01-01", end = "2024-12-31"
  ))
  expect_true(!is.null(out$ui))
  expect_true(is.function(out$server))
})


# ---------------------------------------------------------------------------
# phs_filter_select: now flat-only (errors on tree-shape)
# ---------------------------------------------------------------------------

test_that("phs_filter_select errors when given tree-shaped choices", {
  expect_error(
    phs_filter_select(
      "geo", "area_id", "Geography",
      choices = tree_choices, multiple = TRUE
    ),
    "does not accept hierarchical"
  )
})


# ---------------------------------------------------------------------------
# Form-input mirrors
# ---------------------------------------------------------------------------

test_that("phs_input_select_tree mirrors the filter constructor", {
  x <- phs_input_select_tree(
    "Geography", id = "geo", choices = tree_choices, multiple = TRUE
  )
  expect_s3_class(x, "phs_input_select_tree")
  expect_s3_class(x, "phs_input_select")
  expect_s3_class(x, "phs_input")
  expect_true(x$multiple)
})

test_that("phs_input_select_tree rejects flat choices", {
  expect_error(
    phs_input_select_tree("Geo", id = "geo", choices = c("a", "b")),
    "hierarchical"
  )
})

test_that("phs_input_select_search constructs a type-ahead descriptor", {
  x <- phs_input_select_search(
    "Area", id = "area",
    choices = c("Edinburgh", "Glasgow", "Aberdeen"),
    show_group_labels = TRUE,
    min_chars = 2, max_results = 25
  )
  expect_s3_class(x, "phs_input_select_search")
  expect_s3_class(x, "phs_input_select")
  expect_true(x$search)
  expect_true(x$show_group_labels)
  expect_equal(x$min_chars, 2L)
  expect_equal(x$max_results, 25L)
})

test_that("phs_input_range_date creates a valid descriptor", {
  x <- phs_input_range_date(
    "Date range", id = "dates",
    start = "2020-01-01", end = "2024-12-31"
  )
  expect_s3_class(x, "phs_input_range_date")
  expect_s3_class(x, "phs_input")
})


# ---------------------------------------------------------------------------
# Shared helpers (.flat_choice_leaves, filter_is_no_filter on trees)
# ---------------------------------------------------------------------------

test_that(".flat_choice_leaves handles every choice shape", {
  flatten <- phsshiny:::.flat_choice_leaves
  expect_equal(flatten(c("a", "b", "c")), c("a", "b", "c"))
  expect_equal(flatten(list(G = c("a", "b"))), c("a", "b"))
  expect_equal(flatten(list(G = list("a", "b"))), c("a", "b"))
  expect_equal(
    flatten(list(R1 = list("a", "b"), R2 = list("c"))),
    c("a", "b", "c")
  )
  expect_equal(
    flatten(list(Scotland = list(phs_tree_group("Boards", "L", "G")))),
    c("L", "G")
  )
  expect_equal(flatten(NULL), character(0L))
  expect_equal(flatten(list()), character(0L))
})

test_that("filter_is_no_filter recognises all-leaves selected for tree-shape", {
  x <- phs_filter_select_tree(
    "geo", "area", "Geography",
    choices = list(
      "Region A" = list("Practice 1", "Practice 2"),
      "Region B" = list("Practice 3")
    ),
    multiple = TRUE
  )
  expect_true(phsshiny:::filter_is_no_filter(
    x, c("Practice 1", "Practice 2", "Practice 3")
  ))
  expect_false(phsshiny:::filter_is_no_filter(
    x, c("Practice 1")
  ))
})


# ---------------------------------------------------------------------------
# Chevron rendering: single-mode branches suppress the toggle; multi-mode
# branches keep it.
# ---------------------------------------------------------------------------

test_that("single-select grouped choices do not render a chevron toggle", {
  x <- phs_filter_select_search(
    "area", "area", "Area",
    choices = list(
      "Health Board" = c("NHS Lothian", "NHS GGC"),
      "HSCP"         = c("Edinburgh", "Glasgow City")
    ),
    multiple = FALSE
  )
  html <- as.character(htmltools::renderTags(materialise(x)$ui)$html)
  # Heading still renders ...
  expect_match(html, "phs-tree-label--heading")
  # ... but no chevron toggle is emitted inside the branch.
  branch_html <- regmatches(
    html,
    regexpr('<li[^>]*class="phs-tree-node phs-tree-branch[^"]*"[^>]*>.*?</li>',
            html)
  )
  if (length(branch_html) && nzchar(branch_html)) {
    expect_false(grepl("phs-tree-toggle", branch_html, fixed = TRUE))
  }
})

test_that("multi-select branches still render a chevron toggle", {
  x <- phs_filter_select_tree(
    "geo", "area", "Geography",
    choices = tree_choices, multiple = TRUE
  )
  html <- as.character(htmltools::renderTags(materialise(x)$ui)$html)
  expect_match(html, "phs-tree-toggle")
})
