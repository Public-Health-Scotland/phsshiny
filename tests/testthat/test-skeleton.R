# A component whose data has not been read yet reserves its space and
# says what is coming. The column names come from the contract where
# there is one, from the data where it is already in memory, and from
# nowhere otherwise, which is the same order the rest of the package
# takes a dataset's shape in.

# The parsed markup of a placeholder, for questions about its structure
# rather than about which words appear somewhere in it.
skeleton_doc <- function(tag) {
  xml2::read_html(as.character(tag))
}

skeleton_find <- function(tag, xpath) {
  xml2::xml_find_all(skeleton_doc(tag), xpath)
}

# The paging strip itself, matched on the whole class name so the bars
# inside it are not counted as strips of their own.
pager_xpath <- paste0(
  "//*[contains(concat(' ', normalize-space(@class), ' '), ",
  "' phs-skeleton-pager ')]"
)

skeleton_contract <- function() {
  phs_data_contract(
    name = "Admissions",
    columns = list(
      Year = phs_data_column("gYear"),
      Board = phs_data_column("string"),
      Admissions = phs_data_column("integer")
    ),
    grain = c("Year", "Board"),
    lowest_geography = "S08",
    disclosure_control = phs_disclosure_control("not_required")
  )
}

test_that("declared_columns takes its names from a contract first", {
  d <- phs_data(
    "Admissions",
    function() data.frame(Something = 1L),
    contract = skeleton_contract()
  )
  expect_equal(declared_columns(d), c("Year", "Board", "Admissions"))
})

test_that("declared_columns falls back to a resident frame", {
  frame <- data.frame(Year = 2024L, Board = "NHS Lothian")
  expect_equal(declared_columns(phs_data("A", frame)), c("Year", "Board"))
  expect_equal(declared_columns(frame), c("Year", "Board"))
})

test_that("declared_columns knows nothing about a deferred origin with no contract", {
  expect_null(declared_columns(phs_data("A", function() data.frame(x = 1))))
  expect_null(declared_columns(function() data.frame(x = 1)))
})

test_that("a table placeholder names its columns in a table header", {
  # The names sit in header cells of a real table, so the same rules that
  # place the loaded table's header place these, and the names do not
  # jump when the data lands.
  skeleton <- build_table_skeleton("t1", c("Year", "Board"))
  header <- skeleton_find(skeleton, "//table/thead/tr/th")
  expect_equal(trimws(xml2::xml_text(header)), c("Year", "Board"))
  expect_true(grepl(
    'data-phs-skeleton-for="t1"', as.character(skeleton),
    fixed = TRUE
  ))
})

test_that("a table placeholder is laid out by the loaded table's own rules", {
  # The loaded table carries phs-data-table and sortable headers, and its
  # header height and spacing come from those. The placeholder carries the
  # same, so the two cannot drift apart by one being restyled.
  skeleton <- build_table_skeleton("t1", c("Year", "Board"))
  table <- skeleton_find(skeleton, "//table")
  expect_length(table, 1L)
  expect_match(xml2::xml_attr(table, "class"), "phs-data-table", fixed = TRUE)
  header_classes <- xml2::xml_attr(skeleton_find(skeleton, "//th"), "class")
  expect_true(all(grepl("sorting", header_classes, fixed = TRUE)))
})

test_that("a table placeholder cannot be taken for the loaded table", {
  # The tab download script finds tables by DataTables' own class, so a
  # placeholder carrying it could be offered as data.
  table <- skeleton_find(build_table_skeleton("t1", c("Year")), "//table")
  expect_false(grepl("dataTable", xml2::xml_attr(table, "class"), fixed = TRUE))
})

test_that("a table placeholder right-aligns the columns the table will", {
  # The table right-aligns numeric columns, header and cells alike, so a
  # placeholder that did not would move each of those names sideways
  # when the data lands.
  skeleton <- build_table_skeleton(
    "t1", c("Year", "Board", "Admissions"),
    numeric = c("Year", "Admissions")
  )
  header <- skeleton_find(skeleton, "//thead//th")
  right <- grepl("dt-right", xml2::xml_attr(header, "class"), fixed = TRUE)
  expect_equal(right, c(TRUE, FALSE, TRUE))
  first_row <- skeleton_find(skeleton, "//tbody/tr[1]/td")
  expect_equal(
    grepl("dt-right", xml2::xml_attr(first_row, "class"), fixed = TRUE),
    c(TRUE, FALSE, TRUE)
  )
})

test_that("a table placeholder reserves the paging strip only when the table pages", {
  # The loaded table shows its row count and page buttons only when it has
  # more rows than one page holds, so the placeholder reserves that strip
  # in the same case and not otherwise.
  paged <- build_table_skeleton("t1", c("Year"), rows = 3L, paged = TRUE)
  expect_length(skeleton_find(paged, pager_xpath), 1L)
  single <- build_table_skeleton("t1", c("Year"), rows = 3L, paged = FALSE)
  expect_length(skeleton_find(single, pager_xpath), 0L)
})

test_that("a table placeholder with no known columns still reserves a header", {
  # The loaded table always has a header row, so the placeholder holds
  # one even when it cannot name the columns yet.
  skeleton <- build_table_skeleton("t1", NULL, rows = 2L)
  expect_gt(length(skeleton_find(skeleton, "//thead//th")), 0L)
  expect_length(skeleton_find(skeleton, "//tbody/tr"), 2L)
})

test_that("declared_numeric reads the storage of a resident frame", {
  # The table right-aligns whatever R stores as a number, and a frame
  # already in memory can be asked directly, so it answers first.
  frame <- data.frame(
    Year = 2024L, Board = "NHS Lothian", Rate = 1.5,
    Date = as.Date("2024-01-01")
  )
  expect_equal(declared_numeric(frame), c("Year", "Rate"))
  expect_equal(declared_numeric(phs_data("A", frame)), c("Year", "Rate"))
})

test_that("declared_numeric falls back to the contract's column types", {
  d <- phs_data(
    "Admissions",
    function() data.frame(Something = 1L),
    contract = skeleton_contract()
  )
  expect_equal(declared_numeric(d), c("Year", "Admissions"))
})

test_that("declared_numeric knows nothing about a deferred origin with no contract", {
  expect_null(declared_numeric(phs_data("A", function() data.frame(x = 1))))
})

test_that("declared_rows counts a resident frame and nothing else", {
  frame <- data.frame(Year = 2020:2022)
  expect_equal(declared_rows(frame), 3L)
  expect_equal(declared_rows(phs_data("A", frame)), 3L)
  expect_null(declared_rows(phs_data("A", function() frame)))
})

test_that("a placeholder is hidden from a screen reader", {
  # The card is marked busy, which is what a screen reader should hear.
  # Placeholder rows are not data and must not be read out as if they
  # were.
  for (html in list(
    as.character(build_table_skeleton("t1", c("Year"))),
    as.character(build_chart_skeleton("c1")),
    as.character(build_kpi_skeleton("k1"))
  )) {
    expect_true(grepl('aria-hidden="true"', html, fixed = TRUE))
  }
})

test_that("a table with a contract renders a placeholder naming its columns", {
  d <- phs_data(
    "Admissions",
    function() data.frame(Year = 2024L, Board = "x", Admissions = 1L),
    contract = skeleton_contract()
  )
  ui <- as.character(materialise(phs_table(d))$ui)
  expect_true(grepl("phs-skeleton", ui, fixed = TRUE))
  expect_true(grepl("Board", ui, fixed = TRUE))
})

test_that("a table's placeholder holds as many rows as the table will show", {
  # page_length is the table's own answer to "how many rows will this
  # show", known when the interface is built, so the placeholder should
  # match it rather than a number picked without reference to the table.
  d <- phs_data(
    "Admissions",
    function() data.frame(Year = 2024L, Board = "x", Admissions = 1L),
    contract = skeleton_contract()
  )
  ui <- as.character(materialise(phs_table(d, page_length = 3L))$ui)
  expect_equal(lengths(regmatches(ui, gregexpr("phs-skeleton-row", ui))), 3L)
})

test_that("a table over a short frame reserves its rows and no paging strip", {
  # A frame in memory says how many rows the table will show, which can be
  # fewer than a page, and whether it will page at all.
  frame <- data.frame(Year = 2023:2024, Admissions = c(1L, 2L))
  ui <- materialise(phs_table(frame, page_length = 10L))$ui
  expect_length(skeleton_find(ui, "//*[@data-phs-skeleton-for]//tbody/tr"), 2L)
  expect_length(
    skeleton_find(ui, pager_xpath), 0L
  )
  numeric_header <- skeleton_find(ui, "//*[@data-phs-skeleton-for]//thead//th")
  expect_true(all(grepl("dt-right", xml2::xml_attr(numeric_header, "class"))))
})

test_that("a chart and a KPI reserve their space too", {
  frame <- data.frame(Year = 2024L, Admissions = 1L)
  chart_ui <- as.character(materialise(phs_chart(
    frame,
    render_func = function(data) NULL,
    alt_text = "A chart"
  ))$ui)
  expect_true(grepl("phs-skeleton", chart_ui, fixed = TRUE))
  kpi_ui <- as.character(materialise(phs_kpi(
    frame,
    column = "Admissions", calc = "sum", title = "Admissions"
  ))$ui)
  expect_true(grepl("phs-skeleton", kpi_ui, fixed = TRUE))
})

test_that("a chart with no data tab reserves its space too", {
  # phs_chart() has two body shapes: a tabbed pane (the default, covered
  # above) and this plain wrapper when the data tab is switched off. Each
  # shape has its own place to insert the placeholder, so each needs its
  # own coverage.
  frame <- data.frame(Year = 2024L, Admissions = 1L)
  chart_ui <- as.character(materialise(phs_chart(
    frame,
    render_func = function(data) NULL,
    alt_text = "A chart",
    show_data_tab = FALSE
  ))$ui)
  expect_true(grepl("phs-skeleton", chart_ui, fixed = TRUE))
})

test_that("a chart's data tab holds a table placeholder like any table", {
  # The data tab renders a table of its own, read when the tab is first
  # opened, and it stays blank until then unless it has a placeholder. The
  # placeholder names the output it stands in for, which is how the
  # browser knows to take it away once that table has rendered.
  frame <- data.frame(Year = 2023:2024, Admissions = c(1L, 2L))
  ui <- materialise(phs_chart(
    frame,
    render_func = function(data) NULL, alt_text = "A chart"
  ))$ui
  pane <- skeleton_find(ui, "//*[@role='tabpanel'][contains(@id, '_tab_data')]")
  expect_length(pane, 1L)
  placeholder <- xml2::xml_find_all(pane, ".//*[@data-phs-skeleton-for]")
  expect_length(placeholder, 1L)
  output <- xml2::xml_find_all(pane, ".//*[contains(@class, 'datatables')]")
  expect_equal(
    xml2::xml_attr(placeholder, "data-phs-skeleton-for"),
    xml2::xml_attr(output, "id")
  )
  header <- xml2::xml_find_all(placeholder, ".//thead//th")
  expect_equal(trimws(xml2::xml_text(header)), c("Year", "Admissions"))
})

test_that("a KPI placeholder sits on the figure's own line", {
  # An inline placeholder shares the line the figure will occupy, so the
  # card holds exactly the figure's height rather than a height of its
  # own, and the card does not move when the number lands.
  bar <- skeleton_find(build_kpi_skeleton("k1"), "//*[@data-phs-skeleton-for]")
  expect_equal(xml2::xml_name(bar), "span")
})

test_that("a chart placeholder draws a chart shape", {
  # A plain block reads as empty space. Bars and a line say a chart is on
  # its way without claiming to know which kind.
  glyph <- skeleton_find(build_chart_skeleton("c1"), "//svg")
  expect_length(glyph, 1L)
  expect_gt(length(xml2::xml_find_all(glyph, ".//rect")), 2L)
  expect_length(xml2::xml_find_all(glyph, ".//polyline"), 1L)
  expect_equal(xml2::xml_attr(glyph, "focusable"), "false")
})

test_that("a static KPI has nothing to wait for", {
  ui <- as.character(materialise(phs_kpi(title = "Boards", value = 14))$ui)
  expect_false(grepl("phs-skeleton", ui, fixed = TRUE))
})

test_that("the table placeholder wraps its table in a horizontal scroll box", {
  # The engine wraps the loaded table in a box that scrolls sideways, so the
  # placeholder needs the same box or a wide column set pushes it out of the
  # card and across the filter sidebar. The box has to be an ancestor of the
  # table, because a box beside the table clips nothing.
  doc <- xml2::read_html(
    as.character(build_table_skeleton("tbl", columns = c("Board", "Year")))
  )
  table <- xml2::xml_find_first(doc, "//table")
  ancestors <- xml2::xml_attr(xml2::xml_parents(table), "class")

  expect_true(any(grepl("phs-skeleton-table-scroll", ancestors, fixed = TRUE)))
})

test_that("the row count and page buttons stay outside the scroll box", {
  # The engine leaves them outside its own box, so they must not move
  # sideways with the table or they would be somewhere else when the data
  # lands.
  doc <- xml2::read_html(as.character(build_table_skeleton("tbl", paged = TRUE)))
  pager <- xml2::xml_find_first(doc, "//*[contains(@class,'phs-skeleton-pager')]")
  ancestors <- xml2::xml_attr(xml2::xml_parents(pager), "class")

  expect_false(is.na(xml2::xml_attr(pager, "class")))
  expect_false(any(grepl("phs-skeleton-table-scroll", ancestors, fixed = TRUE)))
})

test_that("the placeholder scroll box scrolls horizontally and not vertically", {
  # Sideways only. The reserved height is the shell's business, and a
  # vertical scrollbar here would hide rows the card has already made room
  # for.
  body <- rule_body(
    scss_rules("components", "_skeleton.scss"),
    ".phs-skeleton-table-scroll"
  )

  expect_match(body, "overflow-x: auto")
  expect_match(body, "overflow-y: hidden")
})

test_that("the placeholder reserves height with a minimum so it can grow", {
  # A fixed height clips at a narrow viewport and at four hundred percent
  # zoom. The lookbehind is what keeps min-height from reading as a fixed
  # one.
  body <- rule_body(
    scss_rules("components", "_skeleton.scss"),
    ".phs-skeleton--table"
  )

  expect_match(body, "min-height")
  expect_no_match(body, "(?<!-)height:\\s*[0-9]", perl = TRUE)
})

test_that("a placeholder with unknown columns draws a narrow table in the same box", {
  # A component whose columns are not known yet draws three unnamed ones,
  # which fit any card. It gets the same box as a wide placeholder, and
  # because that box scrolls only when it has to, three columns show no
  # scrollbar.
  doc <- xml2::read_html(as.character(build_table_skeleton("tbl")))
  headers <- xml2::xml_find_all(doc, "//thead//th")
  table <- xml2::xml_find_first(doc, "//table")
  ancestors <- xml2::xml_attr(xml2::xml_parents(table), "class")

  expect_length(headers, 3L)
  expect_identical(trimws(xml2::xml_text(headers)), rep("", 3L))
  expect_true(any(grepl("phs-skeleton-table-scroll", ancestors, fixed = TRUE)))

  body <- rule_body(
    scss_rules("components", "_skeleton.scss"),
    ".phs-skeleton-table-scroll"
  )
  expect_no_match(body, "overflow-x:\\s*scroll")
})
