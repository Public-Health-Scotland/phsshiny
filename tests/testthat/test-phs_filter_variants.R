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


# ---------------------------------------------------------------------------
# phs_filter_select_scoped (level + area compound)
# ---------------------------------------------------------------------------

geo_lookup <- data.frame(
  level = c("hb",          "hb",      "hb",         "hscp",            "hscp",              "practice"),
  area  = c("NHS Lothian", "NHS GGC", "NHS Tayside","Edinburgh HSCP",  "Glasgow City HSCP", "Practice A"),
  stringsAsFactors = FALSE
)
geo_levels <- c(hb = "Health Board", hscp = "HSCP", practice = "GP Practice")

test_that("phs_filter_select_scoped constructs with sensible defaults", {
  x <- phs_filter_select_scoped(
    "geography", "Geography",
    levels       = geo_levels,
    data         = geo_lookup,
    level_column = "level",
    value_column = "area"
  )
  expect_s3_class(x, "phs_filter_select_scoped")
  expect_s3_class(x, "phs_filter")
  expect_s3_class(x, "phs_input")
  expect_equal(x$selected_level, "hb")
  expect_null(x$selected_value)    # include_all defaults TRUE -> aggregate
  expect_true(x$include_all)
})

test_that("phs_filter_select_scoped validates `data` shape", {
  expect_error(
    phs_filter_select_scoped(
      "x", "x", levels = geo_levels,
      data = list(level = "x", area = "y"),  # not a data frame
      level_column = "level", value_column = "area"
    ),
    "data.frame"
  )
  expect_error(
    phs_filter_select_scoped(
      "x", "x", levels = geo_levels,
      data = geo_lookup,
      level_column = "missing_col", value_column = "area"
    ),
    "not found"
  )
})

test_that("phs_filter_select_scoped validates `levels`", {
  expect_error(
    phs_filter_select_scoped(
      "x", "x",
      levels = c("Health Board", "HSCP"),  # unnamed
      data   = geo_lookup,
      level_column = "level", value_column = "area"
    ),
    "named character vector"
  )
})

test_that("phs_filter_select_scoped errors when selected_level not declared", {
  expect_error(
    phs_filter_select_scoped(
      "x", "x", levels = geo_levels,
      data = geo_lookup,
      level_column = "level", value_column = "area",
      selected_level = "made_up_level"
    ),
    "not one of the declared levels"
  )
})

test_that("phs_filter_select_scoped materialises into a fieldset compound", {
  x <- phs_filter_select_scoped(
    "geo", "Geography", levels = geo_levels,
    data = geo_lookup, level_column = "level", value_column = "area"
  )
  out <- materialise(x)
  expect_true(!is.null(out$ui))
  expect_true(is.function(out$server))

  html <- as.character(htmltools::renderTags(out$ui)$html)
  expect_match(html, "phs-scoped-select")
  expect_match(html, "phs-scoped-select-pair")
  expect_match(html, "phs-scoped-select-arrow")
  expect_match(html, "phs-scoped-select-live")
  # The two sub-controls render via the standard tree-select inner.
  expect_match(html, "phs-tree-select-trigger")
})

test_that("scoped slot: aggregate selection is no-filter; specific area filters", {
  x <- phs_filter_select_scoped(
    "geo", "Geography", levels = geo_levels,
    data = geo_lookup, level_column = "level", value_column = "area"
  )
  # Aggregate (value = NULL) reads as no-filter
  expect_true(phsshiny:::filter_is_no_filter(x, list(level = "hb", value = NULL)))
  # Specific area selection does filter
  expect_false(phsshiny:::filter_is_no_filter(
    x, list(level = "hb", value = "NHS Lothian")
  ))
})

test_that("scoped spec carries level + value with the right operator", {
  x <- phs_filter_select_scoped(
    "geo", "Geography", levels = geo_levels,
    data = geo_lookup, level_column = "level", value_column = "area"
  )
  spec <- phsshiny:::build_filter_spec(
    x, list(level = "hb", value = "NHS Lothian")
  )
  expect_equal(spec$operator, "scoped")
  expect_equal(spec$column$level, "level")
  expect_equal(spec$column$value, "area")
  expect_equal(spec$value$level, "hb")
  expect_equal(spec$value$value, "NHS Lothian")
})

test_that("apply_single_filter scoped matches both level and value columns", {
  x <- phs_filter_select_scoped(
    "geo", "Geography", levels = geo_levels,
    data = geo_lookup, level_column = "level", value_column = "area"
  )
  # Visualisation data uses the same column convention as the lookup.
  viz <- data.frame(
    level = c("hb",          "hb",     "hscp",            "practice"),
    area  = c("NHS Lothian", "NHS GGC", "Edinburgh HSCP", "Practice A"),
    n     = 1:4,
    stringsAsFactors = FALSE
  )
  spec <- phsshiny:::build_filter_spec(
    x, list(level = "hb", value = "NHS Lothian")
  )
  out <- phsshiny:::apply_single_filter(viz, spec)
  expect_equal(nrow(out), 1L)
  expect_equal(out$area, "NHS Lothian")
})

test_that("apply_single_filter scoped with NULL value matches all rows at level", {
  # When the spec encodes a level without a specific value, the level
  # constraint applies but no per-row value constraint does. (We don't
  # produce such a spec via build_filter_spec because filter_is_no_filter
  # short-circuits, but if a caller produces one directly the operator
  # should still behave sensibly.)
  viz <- data.frame(
    level = c("hb", "hb", "hscp"),
    area  = c("A", "B", "C"),
    stringsAsFactors = FALSE
  )
  spec <- list(
    id = "geo", operator = "scoped",
    column = list(level = "level", value = "area"),
    value  = list(level = "hb", value = NULL)
  )
  out <- phsshiny:::apply_single_filter(viz, spec)
  expect_equal(nrow(out), 2L)
})


# ---------------------------------------------------------------------------
# phs_input_select_scoped form-input mirror
# ---------------------------------------------------------------------------

test_that("phs_input_select_scoped constructs and inherits the form-input class chain", {
  x <- phs_input_select_scoped(
    "Geography",
    levels = geo_levels,
    data   = geo_lookup,
    level_column = "level", value_column = "area"
  )
  expect_s3_class(x, "phs_input_select_scoped")
  expect_s3_class(x, "phs_input_select")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_select_scoped materialises into the same fieldset compound", {
  x <- phs_input_select_scoped(
    "Geography",
    levels = geo_levels,
    data   = geo_lookup,
    level_column = "level", value_column = "area"
  )
  out <- materialise(x)
  expect_true(!is.null(out$ui))
  expect_true(is.function(out$server))
  html <- as.character(htmltools::renderTags(out$ui)$html)
  expect_match(html, "phs-scoped-select")
})
