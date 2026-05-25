# Tests for internal filter helpers in utils_filters.R.
#
# Two functions with different semantics:
#
#   filter_is_no_filter(f, val) - "does this value mean no rows are excluded?"
#   filter_value_equals_default(f, val) - "does this value match the default?"
#
# The two can disagree: a select filter with `selected = "2025"` and
# `all_option = "All"` represents a filter (no_filter == FALSE) but pressing
# Clear can only restore "2025" so there is nothing to clear back to
# (value_equals_default == TRUE).
#
# These helpers are not exported; we access them via ::: to pin behaviour.

filter_is_no_filter         <- phsshiny:::filter_is_no_filter
filter_value_equals_default <- phsshiny:::filter_value_equals_default
build_filter_spec           <- phsshiny:::build_filter_spec
get_default_input           <- phsshiny:::get_default_input_value


# ==============================================================================
# filter_is_no_filter — drives data filtering / spec / caption
# ==============================================================================

test_that("filter_is_no_filter: NULL and zero-length values are no-filter", {
  f <- phs_filter_select("x", "X", "X", c("A", "B"), all_option = NULL)
  expect_true(filter_is_no_filter(f, NULL))
  expect_true(filter_is_no_filter(f, character(0)))
})

test_that("filter_is_no_filter: select with all_option is structural, not sentinel-based", {
  # The "All" option is now a tree-branch label rendered above the
  # leaves; selecting it sets every child checkbox. The no-filter state
  # is therefore "every leaf checked" - no sentinel value is involved.
  # The predicate evaluates the same way as the no-all-option case for
  # the same reason: identical inputs always produce identical specs.
  f <- phs_filter_select("x", "X", "X", c("A", "B"),
                          multiple = TRUE, all_option = "All")
  expect_true(filter_is_no_filter(f, c("A", "B")))    # every leaf checked
  expect_true(filter_is_no_filter(f, c("B", "A")))    # set equality
  expect_false(filter_is_no_filter(f, "A"))           # one leaf unchecked

  # Empty value is also no-filter (handled by the NULL / zero-length
  # short-circuit in filter_is_no_filter, regardless of all_option).
  expect_true(filter_is_no_filter(f, character(0)))
})

test_that("filter_is_no_filter: multi-select without all_option requires every choice", {
  # Multi-select without all_option: the only "no exclusion" state is
  # every choice selected. A user-supplied `selected = "A"` represents
  # a filter (not no-filter), so build_filter_spec produces a spec.
  f <- phs_filter_select("x", "X", "X", c("A", "B"),
                          selected = "A", multiple = TRUE, all_option = NULL)
  expect_true(filter_is_no_filter(f, c("A", "B")))      # all selected
  expect_false(filter_is_no_filter(f, "A"))             # the descriptor default
                                                        # is still a filter
  expect_false(filter_is_no_filter(f, "B"))
})

test_that("filter_is_no_filter: single-select without all_option always filters", {
  # Single-select without all_option: the user must always pick exactly
  # one value, so the filter ALWAYS restricts. There is no no-filter
  # state. The descriptor default is still a filter.
  f <- phs_filter_select("x", "X", "X", c("A", "B"),
                          selected = "A", multiple = FALSE, all_option = NULL)
  expect_false(filter_is_no_filter(f, "A"))
  expect_false(filter_is_no_filter(f, "B"))
})

test_that("filter_is_no_filter: range / date_range no-filter at full span", {
  f <- phs_filter_range("y", "Y", "Y", min = 2020, max = 2024)
  expect_true(filter_is_no_filter(f, c(2020, 2024)))
  expect_true(filter_is_no_filter(f, c(2019, 2025)))    # exceeds bounds = no filter
  expect_false(filter_is_no_filter(f, c(2021, 2024)))

  d <- phs_filter_range_date("d", "D", "D",
                              start = as.Date("2020-01-01"),
                              end   = as.Date("2024-12-31"))
  expect_true(filter_is_no_filter(d,
    c(as.Date("2020-01-01"), as.Date("2024-12-31"))
  ))
  expect_false(filter_is_no_filter(d,
    c(as.Date("2021-01-01"), as.Date("2024-12-31"))
  ))
})

test_that("filter_is_no_filter: custom requires identity to default_value (no FALSE fallback)", {
  # The historical predicate also accepted FALSE as default for any
  # default_value, masking bugs where the descriptor's actual default
  # wasn't FALSE. New behaviour: identical(val, default_value) only.
  f <- phs_filter_custom("c", "C", "C", ui = function(ns) NULL,
                          filter_func = function(d, v) d, default_value = 0)
  expect_true(filter_is_no_filter(f, 0))
  expect_false(filter_is_no_filter(f, FALSE))           # no FALSE fallback
  expect_false(filter_is_no_filter(f, 5))
})


# ==============================================================================
# filter_value_equals_default — drives Clear/Reset button visibility
# ==============================================================================

test_that("filter_value_equals_default: select reflects descriptor's `selected`", {
  # The fix for the Year-filter Clear button bug. The descriptor declares
  # `selected = "B"`; pressing Clear can only restore "B", so the Clear
  # button must hide when val == "B" - even though "B" is not the no-
  # filter state (filter_is_no_filter("B") is FALSE; the filter does
  # restrict the data to col == "B").
  f <- phs_filter_select("x", "X", "X", c("A", "B", "C"),
                          selected = "B", multiple = FALSE, all_option = NULL)
  expect_true(filter_value_equals_default(f, "B"))
  expect_false(filter_value_equals_default(f, "A"))
  expect_false(filter_value_equals_default(f, "C"))
})

test_that("filter_value_equals_default: multi-select compares as sets", {
  f <- phs_filter_select("x", "X", "X", c("A", "B", "C"),
                          selected = c("A", "B"),
                          multiple = TRUE, all_option = NULL)
  expect_true(filter_value_equals_default(f, c("A", "B")))
  expect_true(filter_value_equals_default(f, c("B", "A")))   # set equality
  expect_false(filter_value_equals_default(f, "A"))
  expect_false(filter_value_equals_default(f, c("A", "B", "C")))
})

test_that("filter_value_equals_default: range / date_range compare to descriptor `value`", {
  r <- phs_filter_range("y", "Y", "Y", min = 0, max = 100,
                         value = c(10, 90))
  expect_true(filter_value_equals_default(r, c(10, 90)))
  expect_false(filter_value_equals_default(r, c(0, 100)))    # spans range but
                                                             # not the default
  expect_false(filter_value_equals_default(r, c(20, 80)))

  d <- phs_filter_range_date("d", "D", "D",
                              start = as.Date("2020-01-01"),
                              end   = as.Date("2024-12-31"),
                              value = c(as.Date("2021-01-01"),
                                        as.Date("2023-12-31")))
  expect_true(filter_value_equals_default(d,
    c(as.Date("2021-01-01"), as.Date("2023-12-31"))
  ))
  expect_false(filter_value_equals_default(d,
    c(as.Date("2020-01-01"), as.Date("2024-12-31"))
  ))
})

test_that("filter_value_equals_default: custom is identical-to-default", {
  f <- phs_filter_custom("c", "C", "C", ui = function(ns) NULL,
                          filter_func = function(d, v) d, default_value = 0)
  expect_true(filter_value_equals_default(f, 0))
  expect_false(filter_value_equals_default(f, FALSE))
  expect_false(filter_value_equals_default(f, 5))
})


# ==============================================================================
# Predicates DIVERGE for select with a non-default selected — the Clear-button bug
# ==============================================================================

test_that("predicates disagree on select with a partial `selected`", {
  f <- phs_filter_select("yr", "Year", "Year", c("2024", "2025", "2026"),
                          selected = "2025",
                          multiple = TRUE, all_option = "All")

  expect_false(filter_is_no_filter(f, "2025"))         # data IS filtered
  expect_true(filter_value_equals_default(f, "2025"))  # but Clear button hides
})


# ==============================================================================
# build_filter_spec
# ==============================================================================

test_that("build_filter_spec returns NULL when filter is not restricting", {
  # `multiple = TRUE, all_option = NULL`: no rows excluded when every
  # choice is selected (or value is empty).
  f <- phs_filter_select("x", "X", "X", c("A", "B"),
                          multiple = TRUE, all_option = NULL)
  expect_null(build_filter_spec(f, NULL))
  expect_null(build_filter_spec(f, character(0)))
  expect_null(build_filter_spec(f, c("A", "B")))    # all choices = no filter
  expect_false(is.null(build_filter_spec(f, "A"))) # subset = filter
})

test_that("build_filter_spec emits %in% for multi-select, == for single-select", {
  f_multi  <- phs_filter_select("x", "X", "X", c("A", "B"),
                                 multiple = TRUE,  all_option = NULL)
  f_single <- phs_filter_select("x", "X", "X", c("A", "B"),
                                 multiple = FALSE, all_option = NULL)
  # Single-select: any pick is a filter (the only "no filter" state for
  # single-select is impossible without all_option), so spec is non-NULL.
  expect_equal(build_filter_spec(f_multi,  "B")$operator, "%in%")
  expect_equal(build_filter_spec(f_single, "B")$operator, "==")
  expect_equal(build_filter_spec(f_single, "A")$operator, "==")
})

test_that("build_filter_spec produces 'between' operator for range filters", {
  f    <- phs_filter_range("y", "Y", "Y", min = 2020, max = 2024)
  spec <- build_filter_spec(f, c(2021, 2023))
  expect_equal(spec$operator, "between")
  expect_equal(spec$value,    c(2021, 2023))
  expect_equal(spec$column,   "Y")
})

test_that("build_filter_spec produces 'date_between' operator for date_range filters", {
  f    <- phs_filter_range_date("d", "D", "D",
                                 start = as.Date("2020-01-01"),
                                 end   = as.Date("2024-12-31"))
  spec <- build_filter_spec(f, c(as.Date("2021-06-01"), as.Date("2022-06-01")))
  expect_equal(spec$operator, "date_between")
  expect_equal(spec$value,    c(as.Date("2021-06-01"), as.Date("2022-06-01")))
})

test_that("build_filter_spec returns NULL when date_range value has wrong arity", {
  f <- phs_filter_range_date("d", "D", "D",
                              start = as.Date("2020-01-01"),
                              end   = as.Date("2024-12-31"))
  expect_null(build_filter_spec(f, as.Date("2021-06-01")))          # 1 date
  expect_null(build_filter_spec(f, c(as.Date("2021-01-01"),
                                     as.Date("2021-06-01"),
                                     as.Date("2021-12-01"))))       # 3 dates
})

test_that("build_filter_spec carries the filter_func through custom specs", {
  my_fn <- function(d, v) d[d$Value >= v, ]
  f     <- phs_filter_custom("c", "Value", "Value",
                              ui = function(ns) NULL,
                              filter_func = my_fn, default_value = 0)
  spec  <- build_filter_spec(f, 5)
  expect_equal(spec$operator,    "custom")
  expect_equal(spec$value,       5)
  expect_identical(spec$filter_func, my_fn)
})


# ==============================================================================
# get_default_input_value
# ==============================================================================

test_that("get_default_input_value reads declared defaults per filter type", {
  expect_equal(
    get_default_input(phs_filter_select("x", "X", "X", c("A", "B"),
                                         selected = "B", all_option = NULL)),
    "B"
  )
  expect_equal(
    get_default_input(phs_filter_range("y", "Y", "Y",
                                        min = 2020, max = 2024,
                                        value = c(2021, 2023))),
    c(2021, 2023)
  )
  expect_equal(
    get_default_input(phs_filter_range_date("d", "D", "D",
                                             start = as.Date("2020-01-01"),
                                             end   = as.Date("2024-12-31"))),
    c(as.Date("2020-01-01"), as.Date("2024-12-31"))
  )
  expect_equal(
    get_default_input(phs_filter_custom("c", "C", "C",
                                         ui = function(ns) NULL,
                                         filter_func = function(d, v) d,
                                         default_value = 42)),
    42
  )
})

test_that("get_default_input_value falls back to FALSE for custom without default", {
  f <- phs_filter_custom("c", "C", "C",
                          ui = function(ns) NULL,
                          filter_func = function(d, v) d,
                          default_value = NULL)
  expect_false(get_default_input(f))
})


# ==============================================================================
# Round-trip: build_filter_spec → spec_to_input_value → build_filter_spec
# ==============================================================================
# spec_to_input_value is the inverse of build_filter_spec.
# After an Apply → Reset cycle we rely on this round-trip returning to default.

test_that("round-trip build → spec_to_input → build is stable for select", {
  f     <- phs_filter_select("x", "X", "X", c("A", "B", "C"),
                              multiple = TRUE, all_option = NULL)
  spec1 <- build_filter_spec(f, c("A", "B"))
  val   <- phsshiny:::spec_to_input_value(spec1, f)
  spec2 <- build_filter_spec(f, val)
  expect_equal(spec1, spec2)
})

test_that("round-trip build → spec_to_input → build is stable for range", {
  f     <- phs_filter_range("y", "Y", "Y", min = 0, max = 100)
  spec1 <- build_filter_spec(f, c(10, 90))
  val   <- phsshiny:::spec_to_input_value(spec1, f)
  spec2 <- build_filter_spec(f, val)
  expect_equal(spec1, spec2)
})


# ==============================================================================
# Single-select rendering: flat clickable listbox
# ==============================================================================
# Single-select (`multiple = FALSE`) renders as `<li role="option">` rows
# with `aria-selected`, instead of checkbox-tree leaves. The trigger /
# panel / search chrome is shared with multi-select so visual sizing
# doesn't drift. See phs-select-input.js for the click/keyboard handler
# that maintains the listbox "exactly one selected" contract.

build_tree_html <- phsshiny:::build_tree_html

test_that("build_tree_html(mode = 'single') renders leaves as role='option'", {
  html <- as.character(htmltools::tagList(
    build_tree_html(list(A = "A", B = "B"), input_id = "x",
                    selected = "A", mode = "single")
  ))
  expect_match(html, 'role="option"')
  expect_match(html, 'data-value="A"')
  expect_match(html, 'aria-selected="true"')
  # Exactly one option selected (the listbox contract)
  expect_equal(length(gregexpr('aria-selected="true"', html, fixed = TRUE)[[1]]), 1L)
  # No checkbox markup in single mode
  expect_no_match(html, "phs-tree-checkbox", fixed = TRUE)
})

test_that("build_tree_html(mode = 'multi') still renders checkbox leaves", {
  html <- as.character(htmltools::tagList(
    build_tree_html(list(A = "A", B = "B"), input_id = "x",
                    selected = "A", mode = "multi")
  ))
  expect_match(html, "phs-tree-checkbox", fixed = TRUE)
  expect_match(html, 'value="A" checked')
  expect_no_match(html, 'role="option"', fixed = TRUE)
})

test_that("materialise.phs_filter_select(multiple = FALSE) emits listbox markup", {
  f <- phs_filter_select("region", "Region", "Region",
                          choices = c("North", "South", "East"),
                          selected = "South",
                          multiple = FALSE, all_option = NULL)
  result <- materialise(f, ns = shiny::NS("p1"))
  html <- as.character(result$ui)
  # Container reports its mode so the JS binding can branch on it.
  expect_match(html, 'data-mode="single"', fixed = TRUE)
  # The tree wrapper uses listbox semantics in single mode.
  expect_match(html, 'role="listbox"', fixed = TRUE)
  # The pre-selected option carries aria-selected="true".
  expect_match(html, 'data-value="South"[^>]*aria-selected="true"')
  # Other options carry aria-selected="false".
  expect_match(html, 'data-value="North"[^>]*aria-selected="false"')
})

test_that("materialise.phs_filter_select(multiple = TRUE) keeps tree+checkbox markup", {
  f <- phs_filter_select("region", "Region", "Region",
                          choices = c("North", "South", "East"),
                          multiple = TRUE, all_option = NULL)
  result <- materialise(f, ns = shiny::NS("p1"))
  html <- as.character(result$ui)
  expect_match(html, 'data-mode="multi"', fixed = TRUE)
  expect_match(html, 'role="tree"', fixed = TRUE)
  expect_match(html, "phs-tree-checkbox", fixed = TRUE)
  expect_no_match(html, 'role="option"', fixed = TRUE)
})


# ==============================================================================
# "All" option as tree branch (sentinel removed)
# ==============================================================================
# Multi-select with all_option renders the "All" label as a tree branch 
# wrapping the choices, rather than prepending a leaf.

test_that("multi-select with all_option renders the All label as a tree branch", {
  f <- phs_filter_select("region", "Region", "Region",
                          choices = c("North", "South", "East"),
                          multiple = TRUE, all_option = "All Regions")
  result <- materialise(f, ns = shiny::NS("p1"))
  html <- as.character(result$ui)

  # The All label sits on a tree-branch node, not on a leaf.
  expect_match(html, "phs-tree-branch", fixed = TRUE)
  expect_match(html, "All Regions")

  # No sentinel value, no sentinel attributes.
  expect_no_match(html, "__phs_all__", fixed = TRUE)
  expect_no_match(html, "data-has-all-option", fixed = TRUE)
  expect_no_match(html, "data-all-sentinel", fixed = TRUE)

  # All three real choices remain rendered (as leaves under the branch).
  expect_match(html, "North")
  expect_match(html, "South")
  expect_match(html, "East")
  # Each renders with the leaf checkbox value (not as a sentinel placeholder).
  expect_match(html, 'value="North"', fixed = TRUE)
  expect_match(html, 'value="South"', fixed = TRUE)
  expect_match(html, 'value="East"',  fixed = TRUE)
})

test_that("default all_option is silently dropped on single-select", {
  # The constructor strips all_option when multiple = FALSE so that a
  # consumer flipping `multiple` from TRUE to FALSE doesn't see an
  # unexpected listbox option appear with the "All" label.
  f <- phs_filter_select("region", "Region", "Region",
                          choices = c("North", "South"),
                          multiple = FALSE)  # all_option = "All" by default
  expect_null(f$all_option)
  expect_equal(f$selected, "North")  # falls back to first choice
})

test_that("multi-select with all_option defaults selected to every choice", {
  f <- phs_filter_select("region", "Region", "Region",
                          choices = c("North", "South", "East"),
                          multiple = TRUE, all_option = "All Regions")
  expect_equal(f$selected, c("North", "South", "East"))
  expect_true(filter_is_no_filter(f, f$selected))
})
