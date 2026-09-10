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
    phs_tree_group("HSCPs", "Edinburgh", "Glasgow City")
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

test_that("phs_filter_select_search has no unread parameters", {
  expect_false(any(c("show_group_labels", "min_chars", "max_results") %in%
    names(formals(phs_filter_select_search))))
  x <- phs_filter_select_search("s", "col", "Search", choices = c("a", "b"))
  expect_null(x$min_chars)
  expect_true(x$search)
})

test_that("phs_input_select_search has no unread parameters", {
  expect_false(any(c("show_group_labels", "min_chars", "max_results") %in%
    names(formals(phs_input_select_search))))
  x <- phs_input_select_search("s", id = "s", choices = c("a", "b"))
  expect_null(x$min_chars)
  expect_true(x$search)
})

test_that("phs_filter_select_search accepts grouped choices", {
  grouped <- list(
    "Health Board" = c("NHS Lothian", "NHS GGC"),
    "HSCP"         = c("Edinburgh", "Glasgow City")
  )
  x <- phs_filter_select_search(
    "area", "area", "Area",
    choices = grouped
  )
  expect_equal(x$choices, grouped)
})

test_that("phs_filter_select_search rejects tree-shape choices", {
  expect_error(
    phs_filter_select_search(
      "area", "area", "Area",
      choices = tree_choices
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
    "Geography",
    id = "geo", choices = tree_choices, multiple = TRUE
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

test_that("phs_input_range_date creates a valid descriptor", {
  x <- phs_input_range_date(
    "Date range",
    id = "dates",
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
    regexpr(
      '<li[^>]*class="phs-tree-node phs-tree-branch[^"]*"[^>]*>.*?</li>',
      html
    )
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
# phs_filter_select_scoped (level + value compound)
# Two-mode API: wide-format record (primary) or phs_scoped_lookup() (long).
# ---------------------------------------------------------------------------

# Wide-format records fixture: one row per practice, columns per level.
practice_records <- data.frame(
  hb_name = c("NHS Lothian", "NHS Lothian", "NHS GGC", "NHS GGC", "NHS Tayside"),
  hscp_name = c("Edinburgh", "Edinburgh", "Glasgow City", "Glasgow City", "Dundee"),
  practice = c("Practice A", "Practice B", "Practice C", "Practice D", "Practice E"),
  admissions = c(120, 80, 150, 95, 110),
  stringsAsFactors = FALSE
)
practice_levels <- c(
  "Health Board" = "hb_name",
  "HSCP"         = "hscp_name",
  "GP Practice"  = "practice"
)

# Long-format lookup fixture: one row per (level, value).
geography_lookup <- data.frame(
  area_type = c("Health Board", "Health Board", "HSCP", "HSCP", "GP Practice"),
  area_name = c("NHS Lothian", "NHS GGC", "Edinburgh", "Glasgow City", "Practice A"),
  stringsAsFactors = FALSE
)

test_that("phs_filter_select_scoped (records mode) constructs with sensible defaults", {
  x <- phs_filter_select_scoped(
    label  = "Geography",
    data   = practice_records,
    levels = practice_levels
  )
  expect_s3_class(x, "phs_filter_select_scoped")
  expect_s3_class(x, "phs_filter")
  expect_s3_class(x, "phs_input")
  expect_equal(x$mode, "records")
  expect_equal(x$selected_level, "Health Board")
  expect_null(x$selected_value)
  expect_equal(names(x$level_choices), c("Health Board", "HSCP", "GP Practice"))
  expect_setequal(
    x$level_choices$`Health Board`,
    c("NHS Lothian", "NHS GGC", "NHS Tayside")
  )
})

test_that("phs_filter_select_scoped (lookup mode) constructs via phs_scoped_lookup()", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = geography_lookup,
    levels = phs_scoped_lookup(
      level_column = "area_type",
      value_column = "area_name"
    )
  )
  expect_s3_class(x, "phs_filter_select_scoped")
  expect_equal(x$mode, "lookup")
  expect_equal(x$level_column, "area_type")
  expect_equal(x$value_column, "area_name")
  # Levels derived from first-appearance order in the lookup
  expect_equal(
    names(x$level_choices),
    c("Health Board", "HSCP", "GP Practice")
  )
  expect_setequal(
    x$level_choices$`Health Board`,
    c("NHS Lothian", "NHS GGC")
  )
})

test_that("phs_filter_select_scoped errors clearly on malformed levels", {
  expect_error(
    phs_filter_select_scoped(
      label = "x", data = practice_records,
      levels = c("Health Board", "HSCP") # unnamed
    ),
    "named character vector"
  )
  expect_error(
    phs_filter_select_scoped(
      label = "x", data = practice_records,
      levels = c("Health Board" = "missing_col")
    ),
    "Columns referenced by `levels` are not present in `data`"
  )
  expect_error(
    phs_filter_select_scoped(
      label = "x", data = list(), # not a data frame
      levels = c("Health Board" = "hb_name")
    ),
    "data frame"
  )
})

test_that("phs_filter_select_scoped errors when selected_level not declared", {
  expect_error(
    phs_filter_select_scoped(
      label = "x", data = practice_records,
      levels = practice_levels,
      selected_level = "made_up_level"
    ),
    "not one of the declared levels"
  )
})

test_that("phs_filter_select_scoped materialises into a fieldset compound", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = practice_records,
    levels = practice_levels
  )
  out <- materialise(x)
  expect_true(!is.null(out$ui))
  expect_true(is.function(out$server))

  html <- as.character(htmltools::renderTags(out$ui)$html)
  expect_match(html, "phs-scoped-select")
  expect_match(html, "phs-scoped-select-pair")
  expect_match(html, "phs-scoped-select-arrow")
  expect_match(html, "phs-scoped-select-live")
  expect_match(html, "phs-tree-select-trigger")
})

test_that("scoped slot: aggregate selection is no-filter; specific value filters", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = practice_records,
    levels = practice_levels
  )
  expect_true(phsshiny:::filter_is_no_filter(
    x, list(level = "Health Board", value = NULL)
  ))
  expect_false(phsshiny:::filter_is_no_filter(
    x, list(level = "Health Board", value = "NHS Lothian")
  ))
})

test_that("scoped records-mode spec carries by_level column map", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = practice_records,
    levels = practice_levels
  )
  spec <- phsshiny:::build_filter_spec(
    x, list(level = "Health Board", value = "NHS Lothian")
  )
  expect_equal(spec$operator, "scoped")
  expect_equal(spec$column$by_level[["Health Board"]], "hb_name")
  expect_equal(spec$value$level, "Health Board")
  expect_equal(spec$value$value, "NHS Lothian")
  # Lookup-mode fields absent in records-mode spec
  expect_null(spec$column$level)
  expect_null(spec$column$value)
})

test_that("scoped lookup-mode spec carries level + value column names", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = geography_lookup,
    levels = phs_scoped_lookup(
      level_column = "area_type",
      value_column = "area_name"
    )
  )
  spec <- phsshiny:::build_filter_spec(
    x, list(level = "Health Board", value = "NHS Lothian")
  )
  expect_equal(spec$operator, "scoped")
  expect_equal(spec$column$level, "area_type")
  expect_equal(spec$column$value, "area_name")
  expect_null(spec$column$by_level)
})

test_that("apply_single_filter scoped (records mode) filters by per-level column", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = practice_records,
    levels = practice_levels
  )
  spec <- phsshiny:::build_filter_spec(
    x, list(level = "Health Board", value = "NHS Lothian")
  )
  out <- phsshiny:::apply_single_filter(practice_records, spec)
  expect_equal(nrow(out), 2L)
  expect_setequal(out$hb_name, "NHS Lothian")
})

test_that("apply_single_filter scoped (lookup mode) matches level + value columns", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = geography_lookup,
    levels = phs_scoped_lookup(
      level_column = "area_type",
      value_column = "area_name"
    )
  )
  viz <- data.frame(
    area_type = c("Health Board", "Health Board", "HSCP", "GP Practice"),
    area_name = c("NHS Lothian", "NHS GGC", "Edinburgh", "Practice A"),
    n = 1:4,
    stringsAsFactors = FALSE
  )
  spec <- phsshiny:::build_filter_spec(
    x, list(level = "Health Board", value = "NHS Lothian")
  )
  out <- phsshiny:::apply_single_filter(viz, spec)
  expect_equal(nrow(out), 1L)
  expect_equal(out$area_name, "NHS Lothian")
})

# ---------------------------------------------------------------------------
# top_level — synthesised aggregate level
# ---------------------------------------------------------------------------

test_that("top_level prepends a synthesised entry with no real values", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = practice_records,
    levels = practice_levels,
    top_level = "Scotland"
  )
  expect_equal(x$top_level, "Scotland")
  # Synthesised level appears first and has zero values
  expect_equal(names(x$level_choices)[[1L]], "Scotland")
  expect_length(x$level_choices$Scotland, 0L)
  # Default selected_level falls onto top_level
  expect_equal(x$selected_level, "Scotland")
})

test_that("top_level collides with existing level → constructor errors", {
  expect_error(
    phs_filter_select_scoped(
      label = "x", data = practice_records,
      levels = practice_levels,
      top_level = "Health Board"
    ),
    "collides with an existing level"
  )
})

test_that("top_level renders all_label and produces no-filter spec when picked", {
  x <- phs_filter_select_scoped(
    label = "Geography", data = practice_records,
    levels = practice_levels,
    top_level = "Scotland", all_label = "All Scotland"
  )
  out <- materialise(x)
  html <- as.character(htmltools::renderTags(out$ui)$html)
  expect_match(html, "All Scotland")
  # Picking the synthesised top_level resolves to no-filter
  expect_true(phsshiny:::filter_is_no_filter(
    x, list(level = "Scotland", value = NULL)
  ))
})


# ---------------------------------------------------------------------------
# Per-input labels: level_label / value_label
# ---------------------------------------------------------------------------

test_that("paired level_label + value_label hide the legend and render sub-labels", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = practice_records,
    levels = practice_levels,
    level_label = "Level",
    value_label = "Area"
  )
  out <- materialise(x)
  html <- as.character(htmltools::renderTags(out$ui)$html)
  expect_match(html, "visually-hidden") # legend hidden
  expect_match(html, "phs-scoped-select-sub-label") # sub-labels rendered
  expect_match(html, ">Level<")
  expect_match(html, ">Area<")
})

test_that("setting only one of level_label / value_label errors", {
  expect_error(
    phs_filter_select_scoped(
      label = "x", data = practice_records,
      levels = practice_levels,
      level_label = "Level"
    ),
    "set together"
  )
  expect_error(
    phs_filter_select_scoped(
      label = "x", data = practice_records,
      levels = practice_levels,
      value_label = "Value"
    ),
    "set together"
  )
})


# ---------------------------------------------------------------------------
# Empty-value-list handling: synthesised top_level or a level with zero
# real values both resolve to the all_label fallback.
# ---------------------------------------------------------------------------

test_that("an empty level (zero real values) renders all_label as the default", {
  # Add an empty level to records-mode by giving the practice column an
  # NA column (simulating a level that has no real values in this dataset).
  records_with_empty <- practice_records
  records_with_empty$empty_col <- NA_character_
  x <- phs_filter_select_scoped(
    label = "Geo",
    data = records_with_empty,
    levels = c("Empty" = "empty_col", "Health Board" = "hb_name"),
    all_label = "All"
  )
  out <- materialise(x)
  html <- as.character(htmltools::renderTags(out$ui)$html)
  expect_match(html, "All")
  expect_match(html, 'aria-selected="true"')
})


# ---------------------------------------------------------------------------
# phs_input_select_scoped form-input mirror
# ---------------------------------------------------------------------------

test_that("phs_input_select_scoped constructs and inherits the form-input class chain", {
  x <- phs_input_select_scoped(
    label = "Geography",
    data = practice_records,
    levels = practice_levels
  )
  expect_s3_class(x, "phs_input_select_scoped")
  expect_s3_class(x, "phs_input_select")
  expect_s3_class(x, "phs_input")
})

test_that("phs_input_select_scoped materialises into the same fieldset compound", {
  x <- phs_input_select_scoped(
    label = "Geography",
    data = practice_records,
    levels = practice_levels
  )
  out <- materialise(x)
  expect_true(!is.null(out$ui))
  expect_true(is.function(out$server))
  html <- as.character(htmltools::renderTags(out$ui)$html)
  expect_match(html, "phs-scoped-select")
})


# ---------------------------------------------------------------------------
# phs_scoped_lookup() helper
# ---------------------------------------------------------------------------

test_that("phs_scoped_lookup returns an S3 object with the expected shape", {
  spec <- phs_scoped_lookup("area_type", "area_name")
  expect_s3_class(spec, "phs_scoped_lookup")
  expect_equal(spec$level_column, "area_type")
  expect_equal(spec$value_column, "area_name")
  expect_null(spec$level_order)
})

test_that("phs_scoped_lookup level_order overrides discovery order", {
  x <- phs_filter_select_scoped(
    label = "Geography",
    data = geography_lookup,
    levels = phs_scoped_lookup(
      level_column = "area_type",
      value_column = "area_name",
      level_order  = c("GP Practice", "HSCP", "Health Board")
    )
  )
  expect_equal(
    names(x$level_choices),
    c("GP Practice", "HSCP", "Health Board")
  )
})

test_that("phs_scoped_lookup level_order errors on values absent from data", {
  expect_error(
    phs_filter_select_scoped(
      label = "Geography",
      data = geography_lookup,
      levels = phs_scoped_lookup(
        level_column = "area_type",
        value_column = "area_name",
        level_order  = c("Health Board", "Not A Real Level")
      )
    ),
    "Not A Real Level"
  )
})


test_that("select descriptors carry their flat leaf set", {
  flat <- phs_filter_select("f", "col", "Flat", choices = c("a", "b"), multiple = TRUE)
  tree <- phs_filter_select_tree("t", "col", "Tree",
    choices = list(North = list("N1", "N2"), South = list("S1")), multiple = TRUE
  )
  expect_equal(flat$choice_leaves, c("a", "b"))
  expect_equal(tree$choice_leaves, c("N1", "N2", "S1"))
})

test_that("the no-filter check reads the stored leaves", {
  # If the check recomputed from `choices`, changing choice_leaves alone
  # would have no effect. Protects the one-computation design.
  f <- phs_filter_select("f", "col", "Flat", choices = c("a", "b"), multiple = TRUE)
  expect_true(filter_is_no_filter(f, c("a", "b")))
  f$choice_leaves <- c("a", "b", "c")
  expect_false(filter_is_no_filter(f, c("a", "b")))
})

test_that("a filter select and its form-input twin carry the same leaves", {
  # Both surfaces render through the same tree-select code, so both need
  # the flat leaf set computed once at construction rather than one of
  # them recomputing it whenever something asks.
  choices <- list("North region" = c("N1", "N2"), "South region" = "S1")
  filter <- phs_filter_select("f", "col", "Area", choices = choices, multiple = TRUE)
  input <- phs_input_select("Area", id = "f", choices = choices, multiple = TRUE)
  expect_equal(input$choice_leaves, filter$choice_leaves)
  expect_equal(input$choice_leaves, c("N1", "N2", "S1"))
})
