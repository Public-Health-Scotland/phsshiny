# Page filters sit in a sidebar landmark with one labelled group per scope,
# and component filters sit in a toolbar inside their card.

render_html <- function(tag) as.character(htmltools::renderTags(tag)$html)

page_panel <- function(content_page_count = 2L, mode = "instant") {
  materialise(
    phs_control_panel(
      phs_filter_select("board", "Board", "Board", c("A", "B"), multiple = TRUE),
      mode = mode
    ),
    ns = shiny::NS("p"),
    context = list(
      page_id = "p", scope = "page", content_page_count = content_page_count,
      global_items = list(
        phs_filter_select("year", "Year", "Year", c("2024", "2025"), multiple = TRUE)
      )
    )
  )
}

test_that("page scope renders a labelled sidebar with a group per scope", {
  html <- render_html(page_panel()$ui)
  expect_match(html, "<aside[^>]*id=\"p-filter_sidebar\"")
  expect_match(html, "aria-labelledby=\"p-filter_sidebar_title\"", fixed = TRUE)
  expect_match(html, "<fieldset[^>]*id=\"p-group_global\"")
  expect_match(html, "<legend[^>]*>All pages</legend>")
  expect_match(html, "<fieldset[^>]*id=\"p-group_page\"")
  expect_match(html, "<legend[^>]*>This page</legend>")
  expect_match(html, "data-group=\"global\"", fixed = TRUE)
  expect_match(html, "phs-filter-sidebar__footer", fixed = TRUE)
  expect_no_match(html, "phs-control-toggle", fixed = TRUE)
})

test_that("a one-page app shows global and page filters in one group", {
  html <- render_html(page_panel(content_page_count = 1L)$ui)
  expect_no_match(html, "p-group_global", fixed = TRUE)
  expect_match(html, "<legend[^>]*>This page</legend>")
  expect_match(html, "p-year", fixed = TRUE)
  expect_match(html, "p-board", fixed = TRUE)
})

test_that("batch mode puts Apply and the unsaved line in the footer", {
  html <- render_html(page_panel(mode = "batch")$ui)
  footer <- regmatches(html, regexpr("phs-filter-sidebar__footer.*$", html))
  expect_match(footer, "p-apply_filters", fixed = TRUE)
  expect_match(footer, "phs-filter-unsaved", fixed = TRUE)
  expect_match(footer, "Reset all", fixed = TRUE)
})

test_that("a panel holding only switches renders no footer strip", {
  # Apply and Reset all act on filters. A panel with nothing but switches
  # has neither, so the bordered footer strip has nothing to show and
  # should not render at all.
  html <- render_html(materialise(
    phs_control_panel(
      phs_switch("mode", label = "Mode", choices = c("Count", "Rate"))
    ),
    ns = shiny::NS("p"),
    context = list(page_id = "p", scope = "page", content_page_count = 2L)
  )$ui)
  expect_no_match(html, "phs-filter-sidebar__footer", fixed = TRUE)
})

test_that("instant mode footer has Reset all and no Apply", {
  html <- render_html(page_panel(mode = "instant")$ui)
  expect_match(html, "Reset all", fixed = TRUE)
  expect_no_match(html, "p-apply_filters", fixed = TRUE)
})

test_that("component scope renders a labelled toolbar, not a sidebar", {
  result <- materialise(
    phs_control_panel(phs_filter_select("sex", "Sex", "Sex", c("F", "M"))),
    ns = shiny::NS("p-chart1"),
    context = list(
      page_id = "p", scope = "component",
      component_id = "comp_chart1", component_noun = "chart"
    )
  )
  html <- render_html(result$ui)
  expect_match(html, "phs-component-toolbar", fixed = TRUE)
  expect_match(html, "role=\"group\"", fixed = TRUE)
  expect_match(html, "Chart options", fixed = TRUE)
  expect_no_match(html, "<aside", fixed = TRUE)
})

test_that("a component toolbar says Reset, not Reset all", {
  # A component toolbar has exactly one scope (this card's own filters),
  # so "all" would overstate what the button does. The sidebar footer
  # keeps "Reset all" because it can hold more than one group.
  result <- materialise(
    phs_control_panel(phs_filter_select("sex", "Sex", "Sex", c("F", "M"))),
    ns = shiny::NS("p-chart1"),
    context = list(
      page_id = "p", scope = "component",
      component_id = "comp_chart1", component_noun = "chart"
    )
  )
  html <- render_html(result$ui)
  expect_match(html, "Reset\\s*</button>", perl = TRUE)
  expect_no_match(html, "Reset all", fixed = TRUE)
})

test_that("each group's legend is a direct child of its fieldset", {
  # A <legend> only becomes the fieldset's accessible name when it is the
  # fieldset's own child, not nested inside a wrapper div. A regression
  # here would silently drop the group name from the accessibility tree
  # while still looking right on screen.
  html <- render_html(page_panel()$ui)
  expect_match(html, "<fieldset[^>]*>\\s*<legend")
})

test_that("the visible group name mirrors the legend and is aria-hidden", {
  # The legend carries the group's accessible name but is visually-hidden.
  # The heading row's span is what a sighted reader sees, marked
  # aria-hidden so a screen reader is not told the name twice.
  html <- render_html(page_panel()$ui)
  expect_match(html, "<legend[^>]*>This page</legend>")
  expect_match(html, "phs-filter-group__legend visually-hidden", fixed = TRUE)
  name_span <- regmatches(html, regexpr(
    "<span class=\"phs-filter-group__name\"[^>]*>This page</span>", html
  ))
  expect_length(name_span, 1)
  expect_match(name_span, "aria-hidden=\"true\"", fixed = TRUE)
})

test_that("a global item that is only a switch still gets its own group", {
  # The group a switch-only global renders into, and the filters that
  # group's reset would act on, must be decided by the same rule. A
  # switch has no filter to reset, but the group it sits in ("All
  # pages") must still be the one rendered, not silently merged into
  # "This page" because the merge check only counted filters.
  html <- render_html(materialise(
    phs_control_panel(
      phs_filter_select("board", "Board", "Board", c("A", "B"))
    ),
    ns = shiny::NS("p"),
    context = list(
      page_id = "p", scope = "page", content_page_count = 2L,
      global_items = list(
        phs_switch("mode", label = "Mode", choices = c("Count", "Rate"))
      )
    )
  )$ui)
  expect_match(html, "<fieldset[^>]*id=\"p-group_global\"")
  expect_match(html, "<legend[^>]*>All pages</legend>")
  expect_match(html, "<fieldset[^>]*id=\"p-group_page\"")
  expect_match(html, "<legend[^>]*>This page</legend>")
})

test_that("only the page group gets an edit-filters menu", {
  # Optional filters are a page-level feature. phs_app() rejects an
  # optional filter declared in global_controls at build time (see
  # test-filter-integration.R), so the global group in the sidebar never
  # has optional items to offer and renders no edit-filters menu at all.
  html <- render_html(materialise(
    phs_control_panel(
      phs_filter_select("board", "Board", "Board", c("A", "B"), optional = TRUE)
    ),
    ns = shiny::NS("p"),
    context = list(
      page_id = "p", scope = "page", content_page_count = 2L,
      global_items = list(
        phs_filter_select("year", "Year", "Year", c("2024", "2025"))
      )
    )
  )$ui)
  expect_no_match(html, "id=\"p-edit_filters_btn_global\"", fixed = TRUE)
  expect_match(html, "id=\"p-edit_filters_btn_page\"", fixed = TRUE)
  page_group <- regmatches(html, regexpr(
    "(?s)<fieldset[^>]*id=\"p-group_page\".*?</fieldset>", html,
    perl = TRUE
  ))
  expect_match(page_group, "edit_filter_row_board", fixed = TRUE)
})

test_that("the toolbar label follows the component's own noun", {
  # component_noun travels from the descriptor (via component_caption_noun())
  # through build_component_panel() into the panel's context, so the
  # toolbar label and the filter caption always name the component the
  # same way.
  result <- materialise(
    phs_control_panel(phs_filter_select("sex", "Sex", "Sex", c("F", "M"))),
    ns = shiny::NS("p-table1"),
    context = list(
      page_id = "p", scope = "component",
      component_id = "comp_table1", component_noun = "table"
    )
  )
  html <- render_html(result$ui)
  expect_match(html, "Table options", fixed = TRUE)
})

test_that("the footer carries the class the script hides it by", {
  # The script adds phs-filter-sidebar__footer--empty when every control in
  # the footer is hidden, so the class must exist in the stylesheet for that
  # to have an effect.
  scss <- paste(
    readLines(file.path(scss_path(), "components", "_filter-sidebar.scss")),
    collapse = "\n"
  )
  expect_match(scss, "phs-filter-sidebar__footer--empty", fixed = TRUE)
})

test_that("the sidebar body is not a scroll container", {
  # Internal scrolling hides filters from a keyboard and clips dropdowns, so
  # the sidebar grows instead and the page scrolls.
  scss <- readLines(file.path(scss_path(), "components", "_filter-sidebar.scss"))
  body_block <- grep("\\.phs-filter-sidebar__body", scss)
  expect_true(length(body_block) > 0)
  # The wide-screen body block must not set overflow-y: auto. The drawer's own
  # block may, which is why this reads the first block only.
  first <- scss[body_block[[1]]:(body_block[[1]] + 12)]
  expect_false(any(grepl("overflow-y:\\s*auto", first)))
})

# inst/www/js/phs-control-panel.js finds an optional filter's wrapper by
# walking up from its "Edit filters" row to the nearest element matching
# FILTER_SCOPE_SELECTOR (".phs-control-panel, .phs-filter-sidebar") and
# searching inside it. These two tests lock the markup contract that walk
# depends on for each scope it must work in. They cannot exercise the walk
# itself. There is no JS test runner in this package (only R/testthat), so
# a change that narrowed the selector back to one class would pass these
# and only be caught in a browser or by the modular-audit-style discipline
# of reading the script when scope markup changes.
test_that("an optional filter's wrapper sits inside the sidebar the script walks to", {
  html <- render_html(materialise(
    phs_control_panel(
      phs_filter_select("board", "Board", "Board", c("A", "B"), optional = TRUE)
    ),
    ns = shiny::NS("p"),
    context = list(page_id = "p", scope = "page", content_page_count = 2L)
  )$ui)
  doc <- xml2::read_html(paste0("<body>", html, "</body>"))
  wrapper <- xml2::xml_find_first(
    doc,
    "//div[contains(concat(' ', @class, ' '), ' phs-optional-filter-wrapper ')
      and @data-filter-id='board']"
  )
  expect_false(is.na(wrapper))
  ancestor_classes <- vapply(
    xml2::xml_parents(wrapper),
    function(node) xml2::xml_attr(node, "class", default = ""),
    character(1)
  )
  expect_true(any(grepl("phs-filter-sidebar", ancestor_classes, fixed = TRUE)))
})

test_that("a component toolbar's own filters sit inside .phs-control-panel", {
  # Optional filters are page-scope only (build_edit_filters_menu() is
  # skipped entirely for scope == "component" in
  # materialise.phs_control_panel), so there is no edit-filters row to
  # locate a wrapper for at component scope, and no filter-demo page has
  # one either. Confirmed by reading materialise_layout.R and grepping
  # inst/examples/filter-demo/app.R for optional = TRUE (one match, the
  # page-scope filter this file's other test above uses). What still needs
  # checking for this scope is the half of FILTER_SCOPE_SELECTOR the
  # component toolbar actually relies on: that its own filters remain
  # findable under .phs-control-panel, unchanged by this fix.
  result <- materialise(
    phs_control_panel(phs_filter_select("sex", "Sex", "Sex", c("F", "M"))),
    ns = shiny::NS("p-chart1"),
    context = list(
      page_id = "p", scope = "component",
      component_id = "comp_chart1", component_noun = "chart"
    )
  )
  html <- render_html(result$ui)
  doc <- xml2::read_html(paste0("<body>", html, "</body>"))
  filter_input <- xml2::xml_find_first(doc, "//*[@id='p-chart1-sex']")
  expect_false(is.na(filter_input))
  ancestor_classes <- vapply(
    xml2::xml_parents(filter_input),
    function(node) xml2::xml_attr(node, "class", default = ""),
    character(1)
  )
  expect_true(any(grepl("phs-control-panel", ancestor_classes, fixed = TRUE)))
})

test_that("the scope groups are separated by the gap that separates sections", {
  # Twelve pixels separate the filters inside a group, so the groups need a
  # gap large enough that the reader sees two groups rather than one list.
  # Thirty-two is what separates two sections of a page, and reading the
  # same at both scales is the point.
  body <- rule_body(
    scss_rules("components", "_filter-sidebar.scss"),
    ".phs-filter-sidebar__body"
  )

  expect_match(body, "gap: map-get\\(\\$phs-spacing-scale, 8\\)")
})

test_that("a group name and its reset button have room from each other", {
  # The name grows to fill the row, so the column gap is exactly the space
  # between the name and the button. When the name is long enough to wrap
  # the button onto its own line the row gap is what keeps the button off
  # the name, and it is smaller than the space below the heading so the
  # button stays with the name rather than drifting toward the filters.
  body <- rule_body(
    scss_rules("components", "_filter-sidebar.scss"),
    ".phs-filter-group__heading"
  )

  expect_match(body, "column-gap: map-get\\(\\$phs-spacing-scale, 4\\)")
  expect_match(body, "row-gap: map-get\\(\\$phs-spacing-scale, 1\\)")
})

test_that("the edit-filters control belongs to its group and not to the filter above", {
  # Twenty pixels is more than the twelve that separate the filters from
  # each other, so the control is not read as one more filter, and less
  # than the thirty-two between groups, so it reads as the foot of this
  # one.
  body <- rule_body(
    scss_rules("components", "_filter-sidebar.scss"),
    ".phs-filter-group__edit"
  )

  expect_match(body, "margin-top: map-get\\(\\$phs-spacing-scale, 5\\)")
})

test_that("a filter label reserves the same room its group name reserves", {
  # The clear button on a filter and the reset button on a group name are
  # the same 24px control at the right-hand edge, so the space kept clear of
  # each is the same, and a wrapped label's first line runs under neither.
  rules <- scss_rules("components", "_filter-sidebar.scss")
  heading <- rule_body(rules, ".phs-filter-group__heading")
  label <- rule_body(rules, ".phs-filter-sidebar .phs-filter-item-wrapper")

  expect_match(heading, "column-gap: map-get\\(\\$phs-spacing-scale, 4\\)")
  expect_match(label, "padding-right: 40px")
})
