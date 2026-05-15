# Tests for phs_tree_group() constructor and tree-renderer integration.

test_that("phs_tree_group() validates label and stores children", {
  g <- phs_tree_group("Health Boards",
                      "NHS Lothian", "NHS GGC", "NHS Tayside")
  expect_s3_class(g, c("phs_tree_group", "phs_choice"))
  expect_equal(g$label, "Health Boards")
  expect_length(g$children, 3L)
  expect_equal(g$children[[1L]], "NHS Lothian")
})

test_that("phs_tree_group() rejects non-string labels", {
  expect_error(phs_tree_group(NULL))
  expect_error(phs_tree_group(c("a", "b")))
})

test_that("phs_tree_group() accepts nested groups", {
  outer <- phs_tree_group(
    "Outer",
    phs_tree_group("Inner", "Leaf 1", "Leaf 2"),
    "Sibling leaf"
  )
  expect_s3_class(outer$children[[1L]], "phs_tree_group")
  expect_equal(outer$children[[1L]]$label, "Inner")
  expect_equal(outer$children[[2L]], "Sibling leaf")
})

test_that("detect_select_mode() flags a phs_tree_group as tree", {
  # Without explicit nested lists, a phs_tree_group at the top level
  # must still trigger tree-mode rendering — otherwise the group would
  # render via the grouped-mode path.
  choices <- list(
    Scotland = list(phs_tree_group("Boards", "A", "B"))
  )
  expect_equal(detect_select_mode(choices), "tree")
})

test_that("count_tree_leaves() walks through groups transparently", {
  # The leaf count is what drives the search-input auto-show threshold.
  # Groups are structural - only the underlying leaves count.
  choices <- list(
    Scotland = list(
      phs_tree_group("Boards", "A", "B", "C"),
      phs_tree_group("Practices", "X", "Y")
    )
  )
  expect_equal(count_tree_leaves(choices), 5L)
})

test_that("phs_tree_group children render inside a phs-tree-group-children ul", {
  # Structural test: a group's children must live inside a sub-<ul>
  # contained within the group <li>. That's how the visual indent
  # comes for free (the sub-list inherits the standard tree indent
  # rule) and how the search "show children" walker stays simple.
  skip_if_not_installed("xml2")
  filter <- phs_filter_select_tree(
    id = "geography", column = "Area", label = "Geography",
    choices = list(
      Scotland = list(
        phs_tree_group("Health Boards",
                       "NHS Lothian", "NHS GGC")
      )
    ),
    multiple = TRUE
  )
  html <- htmltools::renderTags(materialise(filter)$ui)$html
  doc  <- xml2::read_html(paste0("<div>", html, "</div>"))

  # The group <li> contains a <ul.phs-tree-group-children>.
  group_li <- xml2::xml_find_first(
    doc, "//li[contains(@class, 'phs-tree-group')]"
  )
  expect_false(is.na(xml2::xml_attr(group_li, "class")))
  child_ul <- xml2::xml_find_first(
    group_li, ".//ul[contains(@class, 'phs-tree-group-children')]"
  )
  expect_false(is.na(xml2::xml_attr(child_ul, "class")),
               info = "phs-tree-group must contain a phs-tree-group-children ul")

  # The group's leaves live inside that sub-list.
  leaves <- xml2::xml_find_all(
    child_ul, ".//li[contains(@class, 'phs-tree-leaf')]"
  )
  expect_gte(length(leaves), 2L)
})

test_that("phs_filter_select_tree renders phs_tree_group as a heading row", {
  filter <- phs_filter_select_tree(
    id = "geography", column = "Area", label = "Geography",
    choices = list(
      Scotland = list(
        phs_tree_group("Health Boards",
                       "NHS Ayrshire and Arran", "NHS Lothian"),
        phs_tree_group("GP Practices",
                       "Surgery X", "Surgery Y")
      )
    ),
    multiple = TRUE
  )
  html <- htmltools::renderTags(materialise(filter)$ui)$html

  # Two group headings in the rendered output.
  expect_match(html, "phs-tree-label--group")
  expect_match(html, "Health Boards")
  expect_match(html, "GP Practices")

  # Group nodes carry role="presentation" so screen readers treat them
  # as labels rather than tree items.
  expect_match(html, 'class="phs-tree-node phs-tree-group" role="presentation"')

  # Leaves under each group are still rendered
  for (leaf in c("NHS Ayrshire and Arran", "NHS Lothian",
                 "Surgery X", "Surgery Y")) {
    expect_match(html, leaf)
  }
})
