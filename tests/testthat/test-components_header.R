# Tests for the per-page header renderers + subtype badge dispatch.

# ------------------------------------------------------------------------------
# phs_subtype_badge
# ------------------------------------------------------------------------------

test_that("phs_subtype_badge renders the OSR mark for accredited subtype", {
  badge <- phs_subtype_badge("accredited_official_stats", NULL)
  expect_s3_class(badge, "shiny.tag")
  html <- as.character(badge)
  expect_match(html, "phs-page-header__badge--osr")
  # SVG is inlined directly so the badge is screen-reader-labelled via
  # role + aria-label rather than via a referenced <img alt>.
  expect_match(html, 'role="img"')
  expect_match(html, "Accredited official statistics")
  expect_match(html, "<svg", fixed = TRUE)
})

test_that("phs_subtype_badge renders a pill for official_stats", {
  badge <- phs_subtype_badge("official_stats", NULL)
  expect_s3_class(badge, "shiny.tag")
  html <- as.character(badge)
  expect_match(html, "phs-page-header__badge--pill")
  expect_match(html, "Official statistics")
  expect_no_match(html, "osr-aos-logo")
})

test_that("phs_subtype_badge renders the in-dev pill for official_stats_in_dev", {
  badge <- phs_subtype_badge("official_stats_in_dev", NULL)
  html <- as.character(badge)
  expect_match(html, "phs-page-header__badge--in-dev")
  expect_match(html, "Official statistics in development")
})

test_that("phs_subtype_badge falls back to a generic pill for free-text type", {
  badge <- phs_subtype_badge(NULL, "Annual report")
  html <- as.character(badge)
  expect_match(html, "phs-page-header__badge--pill")
  expect_match(html, "Annual report")
})

test_that("phs_subtype_badge returns NULL when both subtype and type are absent", {
  expect_null(phs_subtype_badge(NULL, NULL))
})

# ------------------------------------------------------------------------------
# phs_home_header_internal
# ------------------------------------------------------------------------------

test_that("phs_home_header_internal renders the gradient variant", {
  ctx <- list(
    app_title = "Test publication",
    app_subtitle = "Quarterly release",
    app_meta = list(
      publication_info = "Hospital activity · Quarterly",
      publication_date = "2026-03-14",
      next_update = "2026-06-13",
      publication_type = "Accredited official statistics"
    ),
    publication_subtype = "accredited_official_stats"
  )
  header <- phs_home_header_internal(ctx)
  html <- as.character(header)
  expect_match(html, "phs-page-header phs-page-header--home")
  # The H1 lives inside a title-row so the badge can flex-align to it
  # alone rather than centring on the whole text block.
  expect_match(html, "phs-page-header__title-row")
  expect_match(html, "phs-page-header__title")
  expect_match(html, "Test publication")
  expect_match(html, "Hospital activity")
  expect_match(html, "phs-page-header__lede")
  expect_match(html, "Quarterly release")
  expect_match(html, "phs-page-header__meta")
  # Date is reformatted to "DD Month YYYY"
  expect_match(html, "14 March 2026")
  expect_match(html, "13 June 2026")
  # OSR badge for accredited subtype
  expect_match(html, "phs-page-header__badge--osr")
})

test_that("phs_home_header_internal renders without subtype-specific chrome when unset", {
  ctx <- list(
    app_title = "Generic dashboard",
    app_subtitle = NULL,
    app_meta = list(),
    publication_subtype = NULL
  )
  header <- phs_home_header_internal(ctx)
  html <- as.character(header)
  expect_match(html, "phs-page-header--home")
  # No badge when neither subtype nor publication_type is supplied
  expect_no_match(html, "phs-page-header__badge")
})

test_that("phs_home_header_internal hides meta-strip when all values are NULL", {
  ctx <- list(
    app_title = "Test",
    app_subtitle = NULL,
    app_meta = list(),
    publication_subtype = NULL
  )
  html <- as.character(phs_home_header_internal(ctx))
  expect_no_match(html, "phs-page-header__meta\\b")
})

test_that("phs_home_header_internal renders eyebrow only when publication_info set", {
  ctx_no_eb <- list(
    app_title = "Test", app_subtitle = NULL, app_meta = list()
  )
  expect_no_match(
    as.character(phs_home_header_internal(ctx_no_eb)),
    "phs-page-header__eyebrow"
  )
  ctx_eb <- list(
    app_title = "Test", app_subtitle = NULL,
    app_meta = list(publication_info = "Maternity statistics")
  )
  expect_match(
    as.character(phs_home_header_internal(ctx_eb)),
    "Maternity statistics"
  )
})


# ------------------------------------------------------------------------------
# build_header_meta_strip — resolution from current_data_release vs metadata
# ------------------------------------------------------------------------------
# The home-header meta-strip prefers fields from the resolved
# `current_data_release` over the descriptor's `metadata` so consumers
# can commit YAML refreshes without touching their app.R on every
# release. The tests below pin the per-field resolution rule.

build_header_meta_strip <- phsshiny:::build_header_meta_strip

test_that("build_header_meta_strip uses current_data_release when present", {
  meta <- list(
    publication_date = "2020-01-01", # should be ignored
    period_covered   = "Old period",
    next_update      = "2020-06-01"
  )
  current <- list(
    date           = "2026-05-10",
    period_covered = "Q1 2026",
    next_update    = "2026-08-12"
  )
  html <- as.character(build_header_meta_strip(meta, current))
  # Formatted via format_publication_date (e.g. "10 May 2026").
  expect_match(html, "10 May 2026", fixed = TRUE)
  expect_match(html, "Q1 2026", fixed = TRUE)
  expect_match(html, "12 August 2026", fixed = TRUE)
  # The 2020 fallback values are NOT present.
  expect_no_match(html, "Old period", fixed = TRUE)
  expect_no_match(html, "2020", fixed = TRUE)
})

test_that("build_header_meta_strip falls back to metadata when state field is missing", {
  # State file has no entries (or no current entry) -> use metadata.
  meta <- list(
    publication_date = "2024-06-15",
    period_covered   = "Annual 2024",
    next_update      = "2025-06-15"
  )
  html <- as.character(build_header_meta_strip(meta, NULL))
  expect_match(html, "15 June 2024", fixed = TRUE)
  expect_match(html, "Annual 2024", fixed = TRUE)
  expect_match(html, "15 June 2025", fixed = TRUE)
})

test_that("build_header_meta_strip mixes per-field: state-file date + metadata period", {
  # Realistic case - the state file fills in date / next_update, and the
  # consumer hand-writes period_covered as a free-text label in metadata
  # (older app that hasn't migrated period_covered into the YAML).
  meta <- list(period_covered = "Annual 2024")
  current <- list(date = "2026-05-10", next_update = "2026-08-12")
  html <- as.character(build_header_meta_strip(meta, current))
  expect_match(html, "10 May 2026", fixed = TRUE)
  expect_match(html, "Annual 2024", fixed = TRUE)
  expect_match(html, "12 August 2026", fixed = TRUE)
})

test_that("build_header_meta_strip returns NULL when no values at all", {
  expect_null(build_header_meta_strip(list(), NULL))
  expect_null(build_header_meta_strip(list(), list()))
})

test_that("build_header_meta_strip skips per-field empties without dropping the strip", {
  # period_covered empty -> only the two date entries appear.
  meta <- list()
  current <- list(date = "2026-05-10", next_update = "2026-08-12")
  html <- as.character(build_header_meta_strip(meta, current))
  expect_match(html, "10 May 2026", fixed = TRUE)
  expect_match(html, "12 August 2026", fixed = TRUE)
  expect_no_match(html, "Period covered", fixed = TRUE)
})

test_that("phs_home_header_internal threads context$current_data_release", {
  # Integration test: the context plumbing reaches build_header_meta_strip.
  ctx <- list(
    app_title = "Test",
    app_meta = list(publication_date = "2020-01-01"), # ignored
    current_data_release = list(
      date           = "2026-05-10",
      period_covered = "Q1 2026"
    )
  )
  html <- as.character(phs_home_header_internal(ctx))
  expect_match(html, "10 May 2026", fixed = TRUE)
  expect_match(html, "Q1 2026", fixed = TRUE)
  expect_no_match(html, "2020", fixed = TRUE)
})

# ------------------------------------------------------------------------------
# phs_page_header_internal — compact per-page header (eyebrow + H1 + badge)
# ------------------------------------------------------------------------------

test_that("phs_page_header_internal renders eyebrow with app title + page H1", {
  ctx <- list(
    app_title = "Hospital Activity",
    app_meta = list(publication_type = "Annual report"),
    publication_subtype = NULL
  )
  page <- list(title = "Trends")
  header <- phs_page_header_internal(ctx, page)
  html <- as.character(header)
  expect_match(html, "phs-page-header phs-page-header--page")
  # Eyebrow shows the app title (since the navbar carries only the logo).
  expect_match(html, "phs-page-header__eyebrow")
  expect_match(html, "Hospital Activity")
  # The compact page variant wraps [eyebrow + H1] in a __text block alongside
  # the badge, so the badge centres against the combined text rather than
  # the H1 alone. This gives the OSR mark space to sit at its 80px
  # accessibility floor without overpowering the H1.
  expect_match(html, "phs-page-header__title-row")
  expect_match(html, "phs-page-header__text")
  expect_match(html, "phs-page-header__title--compact")
  expect_match(html, ">Trends<", fixed = TRUE)
})

test_that("phs_page_header_internal carries the OSR badge on non-home pages", {
  ctx <- list(
    app_title = "Cancer Stats",
    app_meta = list(publication_type = "Accredited official statistics"),
    publication_subtype = "accredited_official_stats"
  )
  header <- phs_page_header_internal(ctx, list(title = "Trends"))
  html <- as.character(header)
  expect_match(html, "phs-page-header__badge--osr")
})

test_that("phs_dashboard_header_internal reuses the page-header chrome", {
  # Dashboards use the same header anatomy as content pages so navigating
  # between page-mode and dashboard-mode tabs does not visually shift the
  # header content.
  page <- list(
    title = "Surveillance", id = "surveillance",
    subtitle = "Q4 2025"
  )
  ctx <- list(app_title = "Hospital Activity Explorer")
  header <- phs_dashboard_header_internal(ctx, page)
  expect_s3_class(header, "shiny.tag")
  html <- as.character(header)
  expect_match(html, "phs-page-header--page", fixed = TRUE)
  expect_false(grepl("phs-page-header--dashboard", html, fixed = TRUE))
  expect_match(html, "Surveillance", fixed = TRUE)
  expect_match(html, "Hospital Activity Explorer", fixed = TRUE)
  expect_match(html, "Q4 2025", fixed = TRUE)
  h1s <- regmatches(html, gregexpr("<h1\\b[^>]*>", html))[[1]]
  expect_length(h1s, 1)
})

test_that("phs_dashboard_header_internal omits subtitle when not provided", {
  page <- list(title = "Surveillance", id = "surveillance")
  ctx <- list(app_title = "Explorer")
  html <- as.character(phs_dashboard_header_internal(ctx, page))
  expect_false(grepl("phs-page-header__subtitle", html, fixed = TRUE))
})

# ------------------------------------------------------------------------------
# format_publication_date
# ------------------------------------------------------------------------------

test_that("format_publication_date formats ISO dates as long-form", {
  expect_equal(format_publication_date("2026-03-14"), "14 March 2026")
})

test_that("format_publication_date returns NULL for NULL or empty input", {
  expect_null(format_publication_date(NULL))
  expect_null(format_publication_date(""))
})

test_that("format_publication_date passes through unparseable strings", {
  # Falls back to the original on parse failure rather than erroring.
  expect_equal(format_publication_date("not-a-date"), "not-a-date")
})

# ------------------------------------------------------------------------------
# DOM placement: home header lives inside the home nav_panel, not globally
# ------------------------------------------------------------------------------

test_that("home page header is rendered inside the home page materialise", {
  # Materialise a home page directly with a publication-like context. The
  # home header should appear as a sibling of <main> inside the panel UI.
  home <- phs_home_page(phs_text("Welcome"))
  ctx <- list(
    page_index = 1L,
    config = list(),
    has_about_data_page = FALSE,
    global_controls = NULL,
    app_title = "Refactor smoke test",
    app_subtitle = "Sentence-case lede",
    app_meta = list(
      publication_info = "Test",
      publication_date = "2026-03-14",
      publication_type = "Annual report"
    ),
    publication_subtype = NULL,
    home_page_id = "home"
  )
  result <- materialise(home, context = ctx)
  html <- as.character(htmltools::renderTags(result$ui)$html)
  # The new per-page header class is present, marked as the home variant.
  expect_match(html, "phs-page-header--home")
  expect_match(html, "Refactor smoke test")
  expect_match(html, "Sentence-case lede")
  # The legacy global header class must NOT appear.
  expect_no_match(html, "phs-app-header")
  # The page <main> sibling is still emitted.
  expect_match(html, "phs-main-content")
})

test_that("non-home page renders the compact per-page header above main", {
  page <- phs_page("Summary", phs_text("Hi"), id = "summary")
  ctx <- list(
    page_index = 2L,
    config = list(),
    has_about_data_page = FALSE,
    global_controls = NULL,
    app_title = "Test app",
    app_subtitle = NULL,
    app_meta = list(publication_type = "Annual report"),
    publication_subtype = NULL,
    home_page_id = "home"
  )
  result <- materialise(page, context = ctx)
  html <- as.character(htmltools::renderTags(result$ui)$html)
  # Compact page-variant header is present; home-only chrome is not.
  expect_match(html, "phs-page-header phs-page-header--page")
  expect_no_match(html, "phs-page-header--home")
  # H1 lives in the header (compact variant), not duplicated inside <main>.
  expect_match(html, "phs-page-header__title--compact")
  # Eyebrow shows the app title.
  expect_match(html, "Test app")
  # The page <main> is still emitted.
  expect_match(html, "phs-main-content")
})

# ------------------------------------------------------------------------------
# Architectural invariants: <header> inside <main>, exactly one <h1> per page,
# control-panel toggle is rendered when the panel has multiple items.
# ------------------------------------------------------------------------------

extract_panel_html <- function(page, context) {
  res <- materialise(page, context = context)
  paste(unlist(htmltools::renderTags(res$ui)$html), collapse = "")
}

test_that("the per-page <header> sits inside <main>, not as a sibling", {
  # Home page
  home <- phs_home_page(phs_text("Welcome"))
  ctx_home <- list(
    page_index = 1L, config = list(), has_about_data_page = FALSE,
    global_controls = NULL,
    app_title = "Test", app_subtitle = "Lede",
    app_meta = list(publication_info = "Eyebrow"),
    publication_subtype = NULL, home_page_id = "home"
  )
  html <- extract_panel_html(home, ctx_home)
  # The <header class="phs-page-header"> is positioned after the opening
  # <main ... > tag, so the <header>'s start index must exceed <main>'s.
  main_open <- regexpr('<main[^>]*"phs-main-content"', html)[1]
  header_open <- regexpr('<header[^>]*"phs-page-header', html)[1]
  expect_true(main_open > 0)
  expect_true(header_open > main_open,
    info = "<header> must appear inside (after) the opening <main>"
  )

  # Content page
  content <- phs_page("Trends", phs_text("Body"), id = "trends")
  ctx_content <- modifyList(ctx_home, list(home_page_id = "home"))
  html2 <- extract_panel_html(content, ctx_content)
  main_open2 <- regexpr('<main[^>]*"phs-main-content"', html2)[1]
  header_open2 <- regexpr('<header[^>]*"phs-page-header', html2)[1]
  expect_true(main_open2 > 0)
  expect_true(header_open2 > main_open2)
})

test_that("each materialised page renders exactly one <h1>", {
  # Home
  home <- phs_home_page(phs_text("Welcome"))
  html_home <- extract_panel_html(home, list(
    page_index = 1L, config = list(), has_about_data_page = FALSE,
    global_controls = NULL,
    app_title = "Test", app_subtitle = "Lede",
    app_meta = list(publication_info = "Eyebrow"),
    publication_subtype = NULL, home_page_id = "home"
  ))
  expect_equal(length(gregexpr("<h1\\b", html_home)[[1]]), 1)

  # Content page
  content <- phs_page("Trends", phs_text("Body"), id = "trends")
  html_content <- extract_panel_html(content, list(
    page_index = 2L, config = list(), has_about_data_page = FALSE,
    global_controls = NULL,
    app_title = "Test", app_subtitle = NULL, app_meta = list(),
    publication_subtype = NULL, home_page_id = "home"
  ))
  expect_equal(length(gregexpr("<h1\\b", html_content)[[1]]), 1)
})

test_that("the filter sidebar renders after the page header", {
  page <- phs_page(
    "Filtered",
    controls = phs_control_panel(
      phs_filter_select("a", "x", "A", choices = c("one", "two")),
      phs_filter_select("b", "y", "B", choices = c("alpha", "beta"))
    ),
    phs_text("Body")
  )
  html <- extract_panel_html(page, list(
    page_index = 1L, config = list(), has_about_data_page = FALSE,
    global_controls = NULL,
    app_title = "Test", app_subtitle = NULL, app_meta = list(),
    publication_subtype = NULL, home_page_id = "home"
  ))
  expect_match(html, "phs-filter-sidebar", fixed = TRUE)
  # The header is the page's introductory content, so it opens before the
  # sidebar that follows it.
  header_open <- regexpr("phs-page-header", html)[1]
  sidebar_open <- regexpr("phs-filter-sidebar", html)[1]
  expect_true(header_open > 0 && sidebar_open > header_open)
})

test_that("phs_page subtitle renders inside the page header text block", {
  page <- phs_page("Trends", phs_text("Body"),
    subtitle = "Quarterly admissions view",
    id = "trends"
  )
  html <- extract_panel_html(page, list(
    page_index = 1L, config = list(), has_about_data_page = FALSE,
    global_controls = NULL,
    app_title = "Test", app_subtitle = NULL, app_meta = list(),
    publication_subtype = NULL, home_page_id = "home"
  ))
  expect_match(html, "phs-page-header__subtitle")
  expect_match(html, "Quarterly admissions view", fixed = TRUE)
})

test_that("the page header has space above it proportionate to the sections", {
  # Sections sit 32px apart. The space above the page title is three
  # quarters of that, which separates the title from the chrome above it
  # without making it read as a sibling of the sections below it.
  header <- scss_rules("components", "_header.scss")
  body <- rule_body(header, ".phs-page-header__inner")

  expect_match(body, "padding-top: map-get\\(\\$phs-spacing-scale, 6\\)")
})

test_that("the home header and content headers share the same space above", {
  # The spacing sits on the shared inner rule, so no variant can set its
  # own and leave the home page out of step with the pages after it.
  header <- scss_rules("components", "_header.scss")
  for (variant in c("--home", "--page")) {
    selector <- paste0(".phs-page-header", variant, " .phs-page-header__inner")
    expect_true(is.na(rule_body(header, selector)), label = selector)
  }
})
