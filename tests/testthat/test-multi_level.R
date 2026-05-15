# Tests for phs_filter_select_tree(multi_level = TRUE).
#
# multi_level is a tree-only concept (single-level enforcement only makes
# sense when the choice space has multiple depths). The client-side
# enforcement lives in phs-select-input.js (see `enforceSingleLevel`).
# These tests cover the descriptor surface and the defensive server-side
# normaliser in `build_filter_spec`.

test_that("phs_filter_select_tree stores multi_level and emits the data attribute", {
  filter <- phs_filter_select_tree(
    id = "geography", column = "Area", label = "Geography",
    choices = list(Scotland = list("NHS Lothian", "NHS GGC")),
    multiple = TRUE,
    multi_level = TRUE
  )
  expect_true(filter$multi_level)

  html <- htmltools::renderTags(materialise(filter)$ui)$html
  expect_match(html, 'data-multi-level="true"')
})

test_that("multi_level is dropped on single-select tree filters", {
  # Single-select can only ever hold one value, so the level concept
  # is meaningless. Mirrors how `max_select` and `all_option` are
  # silently coerced so callers can flip `multiple` without surprises.
  filter <- phs_filter_select_tree(
    id = "x", column = "x", label = "x",
    choices = list(Scotland = list("a", "b", "c")),
    multiple = FALSE,
    multi_level = TRUE
  )
  expect_false(filter$multi_level)
})

test_that("data-multi-level is absent when multi_level = FALSE", {
  filter <- phs_filter_select_tree(
    id = "x", column = "x", label = "x",
    choices = list(Scotland = list("a", "b", "c", "d", "e", "f")),
    multiple = TRUE
  )
  html <- htmltools::renderTags(materialise(filter)$ui)$html
  expect_false(grepl("data-multi-level", html, fixed = TRUE))
})

test_that("value_depths walks the tree correctly", {
  # Branch labels themselves are selectable values (the all_option
  # wrapping uses them as checkbox values), so the branch sits at the
  # surrounding depth while its descendants nest one deeper.
  choices <- list(
    "NHS Lothian" = c("RIE", "WGH"),
    "NHS GGC"     = c("QEUH", "GRI")
  )
  depths <- phsshiny:::value_depths(choices)
  expect_equal(depths[["NHS Lothian"]], 1L)
  expect_equal(depths[["RIE"]], 2L)
  expect_equal(depths[["QEUH"]], 2L)
})

test_that("value_depths skips phs_tree_group nodes", {
  # Groups are structural - their children stay at the surrounding level
  choices <- list(
    Scotland = list(
      phs_tree_group("Health Boards", "NHS Lothian", "NHS GGC")
    )
  )
  depths <- phsshiny:::value_depths(choices)
  expect_equal(depths[["NHS Lothian"]], 2L)
  expect_equal(depths[["NHS GGC"]], 2L)
})

test_that("build_filter_spec prunes cross-level values for multi_level", {
  filter <- phs_filter_select_tree(
    id = "geo", column = "Area", label = "Geography",
    choices = list(
      "NHS Lothian" = list("RIE", "WGH"),
      "NHS GGC"     = list("QEUH", "GRI")
    ),
    multiple = TRUE,
    multi_level = TRUE
  )
  # Submit a payload that mixes a branch and two leaves. The deepest
  # depth wins (leaves), so the branch is dropped.
  spec <- build_filter_spec(filter, c("NHS Lothian", "RIE", "WGH"))
  expect_equal(sort(spec$value), c("RIE", "WGH"))
})

test_that("build_filter_spec leaves single-level values untouched", {
  filter <- phs_filter_select_tree(
    id = "geo", column = "Area", label = "Geography",
    choices = list(
      "NHS Lothian" = list("RIE", "WGH"),
      "NHS GGC"     = list("QEUH", "GRI")
    ),
    multiple = TRUE,
    multi_level = TRUE
  )
  spec <- build_filter_spec(filter, c("RIE", "QEUH"))
  expect_equal(sort(spec$value), c("QEUH", "RIE"))
})

test_that("build_filter_spec without multi_level keeps mixed values", {
  # Sanity check: the normalisation only fires when multi_level = TRUE.
  filter <- phs_filter_select_tree(
    id = "geo", column = "Area", label = "Geography",
    choices = list(
      "NHS Lothian" = list("RIE", "WGH")
    ),
    multiple = TRUE
  )
  spec <- build_filter_spec(filter, c("NHS Lothian", "RIE"))
  expect_setequal(spec$value, c("NHS Lothian", "RIE"))
})
