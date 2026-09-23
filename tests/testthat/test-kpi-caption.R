# ============================================================================
# KPI filter caption - the card says which filters shaped its number
# ============================================================================
# A headline figure that silently reflects a hidden filter is the component
# most able to mislead, so every KPI that reads filter state carries a
# caption slot. The slot is bounded by construction: two or fewer applied
# filters show their values, more than two show names only, and the full
# detail goes in the accessible name so a screen reader and the tooltip
# still get everything.
#
# A filter that could not be applied to this card's data is never
# abbreviated, because that is the case where a reader would otherwise be
# misled about what the number covers.
#
# These tests build the outcome record directly, in the shape
# apply_filter_set() produces, rather than installing filter reactives to
# be re-read.

build_kpi_filter_caption <- phsshiny:::build_kpi_filter_caption

# The caption's only read from session$userData is the global descriptor
# list, used to resolve each filter's human label.
make_kpi_caption_session <- function(global_descs = list()) {
  ud <- new.env(parent = emptyenv())
  ud$global_filter_descriptors <- global_descs
  list(userData = ud)
}

# One outcome record entry, shaped like apply_filter_set() produces.
make_kpi_outcome <- function(id, column, operator, value,
                             outcome = "applied", reason = NULL) {
  list(
    id      = id,
    spec    = list(id = id, column = column, operator = operator, value = value),
    outcome = outcome,
    reason  = reason
  )
}

# A select descriptor for `id`, so the caption has a label to find.
kpi_caption_desc <- function(id, label, choices) {
  phs_filter_select(id, label, label,
    choices = choices, selected = choices[[1]],
    multiple = TRUE, all_option = NULL
  )
}

# The rendered text a sighted reader sees, with the attributes stripped.
kpi_caption_visible <- function(tag) {
  xml2::xml_text(xml2::read_html(as.character(tag)))
}

kpi_caption_tag <- function(outcomes, descs) {
  shiny::isolate(
    build_kpi_filter_caption(
      session            = make_kpi_caption_session(global_descs = descs),
      filter_descriptors = list(),
      outcomes_r         = function() outcomes
    )()
  )
}


test_that("two applied filters show their values in the visible text", {
  descs <- list(
    kpi_caption_desc("year", "Year", c("2024", "2025")),
    kpi_caption_desc("board", "Health Board", c("NHS Lothian", "NHS Fife"))
  )
  outcomes <- list(
    make_kpi_outcome("year", "Year", "%in%", "2024"),
    make_kpi_outcome("board", "Board", "%in%", "NHS Lothian")
  )

  tag <- kpi_caption_tag(outcomes, descs)
  visible <- kpi_caption_visible(tag)

  expect_match(visible, "Year: 2024", fixed = TRUE)
  expect_match(visible, "Health Board: NHS Lothian", fixed = TRUE)
})

test_that("three applied filters show names only, with values in the accessible name", {
  descs <- list(
    kpi_caption_desc("year", "Year", c("2024", "2025")),
    kpi_caption_desc("board", "Health Board", c("NHS Lothian", "NHS Fife")),
    kpi_caption_desc("sex", "Sex", c("Female", "Male"))
  )
  outcomes <- list(
    make_kpi_outcome("year", "Year", "%in%", "2024"),
    make_kpi_outcome("board", "Board", "%in%", "NHS Lothian"),
    make_kpi_outcome("sex", "Sex", "%in%", "Female")
  )

  tag <- kpi_caption_tag(outcomes, descs)
  visible <- kpi_caption_visible(tag)

  # Names, so the line cannot grow without limit.
  expect_match(visible, "Year", fixed = TRUE)
  expect_match(visible, "Health Board", fixed = TRUE)
  expect_match(visible, "Sex", fixed = TRUE)
  expect_false(grepl("2024", visible, fixed = TRUE))
  expect_false(grepl("NHS Lothian", visible, fixed = TRUE))

  # The values are still reachable, by screen reader and by tooltip, in
  # the grouped-by-scope form used everywhere the full detail is shown.
  full <- tag$attribs[["aria-label"]]
  expect_match(full, "Year = 2024", fixed = TRUE)
  expect_match(full, "Health Board = NHS Lothian", fixed = TRUE)
  expect_match(full, "Sex = Female", fixed = TRUE)
  expect_identical(tag$attribs[["title"]], full)
})

test_that("a failed filter shows in full alongside three applied ones", {
  descs <- list(
    kpi_caption_desc("year", "Year", c("2024", "2025")),
    kpi_caption_desc("board", "Health Board", c("NHS Lothian", "NHS Fife")),
    kpi_caption_desc("sex", "Sex", c("Female", "Male")),
    kpi_caption_desc("age", "Age band", c("0-17", "18-64"))
  )
  outcomes <- list(
    make_kpi_outcome("year", "Year", "%in%", "2024"),
    make_kpi_outcome("board", "Board", "%in%", "NHS Lothian"),
    make_kpi_outcome("sex", "Sex", "%in%", "Female"),
    make_kpi_outcome("age", "Age", "%in%", "0-17", outcome = "failed")
  )

  tag <- kpi_caption_tag(outcomes, descs)
  visible <- kpi_caption_visible(tag)

  # Abbreviation applies to the applied filters only.
  expect_false(grepl("2024", visible, fixed = TRUE))
  expect_match(visible, "Age band could not be applied", fixed = TRUE)
  expect_match(tag$attribs[["aria-label"]], "Age band could not be applied",
    fixed = TRUE
  )
})

test_that("a skipped filter shows in full, never abbreviated", {
  descs <- list(
    kpi_caption_desc("year", "Year", c("2024", "2025")),
    kpi_caption_desc("board", "Health Board", c("NHS Lothian", "NHS Fife")),
    kpi_caption_desc("sex", "Sex", c("Female", "Male"))
  )
  outcomes <- list(
    make_kpi_outcome("year", "Year", "%in%", "2024"),
    make_kpi_outcome("board", "Board", "%in%", "NHS Lothian"),
    make_kpi_outcome("sex", "Sex", "%in%", "Female",
      outcome = "skipped",
      reason = "column \"Sex\" absent from this dataset"
    )
  )

  tag <- kpi_caption_tag(outcomes, descs)
  visible <- kpi_caption_visible(tag)

  expect_match(visible, "Sex not applied", fixed = TRUE)
  expect_match(visible, "absent from this dataset", fixed = TRUE)
})

test_that("no outcomes returns NULL", {
  expect_null(kpi_caption_tag(list(), list()))
})

test_that("a KPI carries the caption slot when anything can narrow it", {
  # The slot is the place the caption appears, so it is there whenever the
  # card can be narrowed, by the page and global filters it has not opted
  # out of or by a panel of its own. A card nothing can narrow has no slot,
  # which test-caption-output.R holds, because a slot that never receives a
  # value leaves its card marked busy for the whole session.
  kpi <- phs_kpi(
    data.frame(n = c(1, 2, 3)),
    column = "n", calc = "sum", title = "Admissions"
  )
  html <- htmltools::renderTags(materialise(kpi)$ui)$html
  expect_match(html, 'class="[^"]*\\bphs-kpi-caption\\b[^"]*"',
    label = "a filtered KPI renders the caption slot"
  )

  own_panel <- phs_kpi(
    data.frame(n = c(1, 2, 3)),
    column = "n", calc = "sum", title = "Admissions", filters = NULL,
    controls = phs_control_panel(
      phs_filter_select("n", "n", "Count", c(1, 2, 3), multiple = TRUE)
    )
  )
  html_panel <- htmltools::renderTags(materialise(own_panel)$ui)$html
  expect_match(html_panel, 'class="[^"]*\\bphs-kpi-caption\\b[^"]*"',
    label = "a KPI narrowed only by its own panel renders the caption slot"
  )
})
