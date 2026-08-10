# Modular-audit guards. These tests don't check rendered output. Instead
# they enforce structural invariants the package promises to maintain so
# the override surface against bslib + DT internals stays explicit and
# bounded.
#
# Each test asserts a *budget*, not zero. When a budget is exceeded
# deliberately (e.g. a new bslib release requires more inline-style
# overrides), bump the threshold here and document the reason in NEWS.

scss_dir <- system.file("sass", package = "phsshiny")
js_dir   <- system.file("www", "js", package = "phsshiny")
r_dir    <- system.file("R", package = "phsshiny")
# When running from `devtools::test()` system.file() resolves to the
# source tree. Fall back to the repository copy when the package is not
# yet installed.
if (!nzchar(scss_dir)) scss_dir <- "../../inst/sass"
if (!nzchar(js_dir))   js_dir   <- "../../inst/www/js"

read_scss_files <- function() {
  files <- list.files(file.path(scss_dir, "components"),
                      pattern = "\\.scss$", full.names = TRUE)
  c(files,
    list.files(scss_dir, pattern = "^phs-.*\\.scss$", full.names = TRUE))
}

# --- !important budget ------------------------------------------------------
test_that("!important usage stays within budget", {
  # Current total: 95 instances. Concentrated in:
  #   _tables.scss (34) - DT runtime-inline-style overrides
  #   _cards.scss  (20) - bslib card chrome (overflow, padding)
  #   _navbar.scss (14) - Bootstrap navbar overrides
  #   _control-bar.scss (14) - reset / apply confirm panels
  #   phs-base.scss (6)  - skip link + .phs-hidden utility
  #
  # The remaining instances fight either bslib defaults or DT's
  # runtime-injected inline styles. Any reduction below this budget
  # should be deliberate (e.g. wider use of .phs-card scoping).
  budget <- 100
  files  <- read_scss_files()
  total  <- sum(vapply(files, function(f) {
    sum(grepl("!important", readLines(f, warn = FALSE), fixed = TRUE))
  }, integer(1)))
  expect_lte(total, budget,
             label = "!important total across inst/sass/")
})

# --- JS module isolation ----------------------------------------------------
test_that("every phs-*.js module has a top-level try/catch safety net", {
  files <- list.files(js_dir, pattern = "^phs-.*\\.js$", full.names = TRUE)
  for (f in files) {
    src <- paste(readLines(f, warn = FALSE), collapse = "\n")
    expect_match(
      src, "\\[phsshiny:", info = paste("Missing safety net in", basename(f))
    )
  }
})

# --- inline-style audit -----------------------------------------------------
# Public-facing materialiser files should be class-driven. The form
# system is experimental and exempt.
test_that("core materialise / component files have no inline style attrs", {
  core_files <- c(
    "../../R/materialise_layout.R",
    "../../R/materialise_components.R",
    "../../R/materialise_dashboard.R",
    "../../R/components_header.R",
    "../../R/components_footer.R",
    "../../R/components_navbar.R",
    "../../R/components_banner.R",
    "../../R/utils_content.R"
  )
  core_files <- core_files[file.exists(core_files)]
  skip_if(length(core_files) == 0, "core files not found at expected paths")

  for (f in core_files) {
    src <- paste(readLines(f, warn = FALSE), collapse = "\n")
    expect_false(
      grepl('style\\s*=\\s*"', src),
      info = paste("Inline style= attribute found in", basename(f))
    )
  }
})

# --- Filter-caption performance guard ---------------------------------------
test_that("R/utils_filters.R contains no suspendWhenHidden override", {
  f <- "../../R/utils_filters.R"
  skip_if_not(file.exists(f), "utils_filters.R not found at expected path")
  src <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_false(
    grepl("suspendWhenHidden\\s*=", src),
    info = "suspendWhenHidden override reintroduced in R/utils_filters.R"
  )
})

# --- DT scroll-boundary symmetry -------------------------------------------
# `.phs-table-body` is the single scroll boundary for wide DT tables (see
# `_cards.scss`). Both `phs_table` and `phs_chart(show_data_tab = TRUE)`
# render DT widgets, and both must wrap their DTOutput in this class —
# otherwise the table can push its container past the viewport and trigger
# a full-page horizontal scrollbar. Locking the symmetry here so a future
# refactor on one materialiser can't silently drop the wrapper on the other.

test_that("phs_table wraps DTOutput in .phs-table-body", {
  tbl <- phs_table(data.frame(x = 1:3, y = letters[1:3]))
  html <- htmltools::renderTags(materialise(tbl)$ui)$html
  # `.phs-table-body` div should wrap the DT shiny output. Use a broad
  # match because htmltools may reorder attributes. The class token
  # itself is what must stay present.
  expect_match(html, 'class="[^"]*\\bphs-table-body\\b[^"]*"',
               label = "phs_table output wraps DTOutput in .phs-table-body")
})

test_that("phs_chart data tab wraps DTOutput in .phs-table-body", {
  chart <- phs_chart(
    data.frame(x = 1:5, y = 1:5),
    function(data) plot(data$x, data$y),
    title         = "T",
    alt_text      = "Test chart",
    show_data_tab = TRUE
  )
  html <- htmltools::renderTags(materialise(chart)$ui)$html
  expect_match(html, 'class="[^"]*\\bphs-table-body\\b[^"]*"',
               label = "phs_chart data tab wraps DTOutput in .phs-table-body")
  # The wrapper must live inside the data tab-pane so the scroll
  # boundary is per-tab rather than wrapping the whole card body.
  # Walk the page structure (the DOM, short for Document Object Model,
  # the tree of nested elements a browser builds from HTML) rather than
  # relying on text-order, which htmltools is free to reshuffle. xml2 is
  # a Suggests-only dependency, so skip this part of the assertion when
  # the package isn't available.
  skip_if_not_installed("xml2")
  doc <- xml2::read_html(paste0("<div>", html, "</div>"))
  data_panes <- xml2::xml_find_all(
    doc, "//div[contains(@class, 'tab-pane') and not(contains(@class, 'show'))]"
  )
  hits <- vapply(data_panes, function(node) {
    length(xml2::xml_find_all(node, ".//*[contains(@class, 'phs-table-body')]")) > 0L
  }, logical(1))
  expect_true(any(hits),
              label = ".phs-table-body sits inside the data tab-pane")
})

# --- tree-select rendering parity ------------------------------------------
# `phs_filter_select` and `phs_input_select` both render through the shared
# `build_tree_select_inner()` helper so anything the helper supports
# (search, max_select, max_select_counter, expand_level) lands on both.
test_that("filter select and input select emit the same tree-select shell", {
  filt <- phs_filter_select(
    "x", "x", "x",
    choices = c("a", "b", "c", "d", "e", "f"),
    multiple = TRUE
  )
  inp <- phs_input_select(
    "x", id = "x",
    choices = c("a", "b", "c", "d", "e", "f"),
    multiple = TRUE
  )

  filt_html <- htmltools::renderTags(materialise(filt)$ui)$html
  inp_html  <- htmltools::renderTags(materialise(inp)$ui)$html

  # The shared shell tokens — same trigger button class, same panel class,
  # same search input class (when applicable). The IDs and label markup
  # differ between filter and input contexts, which is expected.
  shared <- c(
    "phs-tree-select", "phs-tree-select-trigger",
    "phs-tree-select-panel", "phs-tree-select-tree",
    "phs-tree-select-search"
  )
  for (tok in shared) {
    expect_match(filt_html, tok,
                 info = paste0("missing on filter:  ", tok))
    expect_match(inp_html,  tok,
                 info = paste0("missing on input:   ", tok))
  }
})

# Tree / search variants must render the same shell as their flat siblings.
test_that("tree / search variants emit the same tree-select shell", {
  tree_choices <- list(
    Scotland = list(
      phs_tree_group("Health Boards", "NHS Lothian", "NHS GGC"),
      phs_tree_group("HSCPs", "Edinburgh", "Glasgow City")
    )
  )
  flat_choices <- c("a", "b", "c", "d", "e", "f")

  variants <- list(
    list(
      filt = phs_filter_select_tree(
        "x", "x", "x", choices = tree_choices, multiple = TRUE
      ),
      inp  = phs_input_select_tree(
        "x", id = "x", choices = tree_choices, multiple = TRUE
      )
    ),
    list(
      filt = phs_filter_select_search(
        "x", "x", "x", choices = flat_choices, multiple = TRUE
      ),
      inp  = phs_input_select_search(
        "x", id = "x", choices = flat_choices, multiple = TRUE
      )
    )
  )

  shared <- c(
    "phs-tree-select", "phs-tree-select-trigger",
    "phs-tree-select-panel", "phs-tree-select-tree"
  )
  for (pair in variants) {
    filt_html <- htmltools::renderTags(materialise(pair$filt)$ui)$html
    inp_html  <- htmltools::renderTags(materialise(pair$inp)$ui)$html
    for (tok in shared) {
      expect_match(filt_html, tok,
                   info = paste0("missing on filter variant: ", tok))
      expect_match(inp_html, tok,
                   info = paste0("missing on input variant: ", tok))
    }
  }
})

# --- bare hex colours -------------------------------------------------------
test_that("component SCSS uses tokens not bare hex colours", {
  files <- list.files(file.path(scss_dir, "components"),
                      pattern = "\\.scss$", full.names = TRUE)
  for (f in files) {
    lines <- readLines(f, warn = FALSE)
    # Bare hex on color / background-color, excluding fallback hex
    # inside var() expressions (`var(--phs-color-fg, #333)` is fine).
    offenders <- lines[grepl(
      "(color|background-color):\\s*#[0-9A-Fa-f]+;",
      lines
    ) & !grepl("var\\(--", lines)]
    if (length(offenders) > 0) {
      fail(paste0(
        "Bare hex colour in ", basename(f),
        ": ", paste(offenders, collapse = " / "),
        " - use --phs-color-* tokens instead."
      ))
    } else {
      succeed()
    }
  }
})

# The contract files describe and check a data product and know nothing about
# an application. Keeping them free of the user interface packages is what
# makes moving them to a companion package a file move rather than a rewrite.
# The policy layer is deliberately not in this set, because deciding what
# happens on a mismatch is a property of the application framework.

test_that("the contract files do not reach into the user interface packages", {
  files <- list.files("../../R", pattern = "^phs_data_contract.*\\.R$",
                      full.names = TRUE)
  # An installed copy of the package keeps only the compiled R directory,
  # not the individual source files this pattern matches, so this guard
  # has nothing to check there. Skip rather than fail in that case, the
  # same way the other file-based guards above do.
  skip_if(length(files) == 0, "contract R files not found at expected path")

  for (f in files) {
    src <- paste(readLines(f, warn = FALSE), collapse = "\n")
    src <- gsub("#[^\n]*", "", src)   # comments may mention anything

    expect_false(grepl("shiny::|bslib::|htmltools::|DT::|plotly::", src),
                 info = paste("reaches into the framework:", basename(f)))
  }
})

test_that("the contract files do not read configuration or session state", {
  files <- list.files("../../R", pattern = "^phs_data_contract.*\\.R$",
                      full.names = TRUE)
  skip_if(length(files) == 0, "contract R files not found at expected path")

  for (f in files) {
    src <- paste(readLines(f, warn = FALSE), collapse = "\n")
    src <- gsub("#[^\n]*", "", src)

    expect_false(grepl("phs_config_get|session\\$userData|getDefaultReactiveDomain",
                       src),
                 info = paste("reads ambient state:", basename(f)))
  }
})
