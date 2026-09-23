# Modular-audit guards. These tests don't check rendered output. Instead
# they enforce structural invariants the package promises to maintain so
# the override surface against bslib + DT internals stays explicit and
# bounded.
#
# Each test asserts a *budget*, not zero. When a budget is exceeded
# deliberately (e.g. a new bslib release requires more inline-style
# overrides), bump the threshold here and document the reason in NEWS.

scss_dir <- system.file("sass", package = "phsshiny")
js_dir <- system.file("www", "js", package = "phsshiny")
r_dir <- system.file("R", package = "phsshiny")
# When running from `devtools::test()` system.file() resolves to the
# source tree. Fall back to the repository copy when the package is not
# yet installed.
if (!nzchar(scss_dir)) scss_dir <- "../../inst/sass"
if (!nzchar(js_dir)) js_dir <- "../../inst/www/js"

read_scss_files <- function() {
  files <- list.files(file.path(scss_dir, "components"),
    pattern = "\\.scss$", full.names = TRUE
  )
  c(
    files,
    list.files(scss_dir, pattern = "^phs-.*\\.scss$", full.names = TRUE)
  )
}

# --- !important budget ------------------------------------------------------
test_that("!important usage stays within budget", {
  # Current total: 95 instances. Concentrated in:
  #   _tables.scss (34) - DT runtime-inline-style overrides
  #   _cards.scss  (20) - bslib card chrome (overflow, padding)
  #   _navbar.scss (15) - Bootstrap navbar overrides
  #   _control-bar.scss (12) - reset / apply confirm panels
  #   phs-base.scss (6)  - skip link + .phs-hidden utility
  #
  # The remaining instances fight either bslib defaults or DT's
  # runtime-injected inline styles. Any reduction below this budget
  # should be deliberate (e.g. wider use of .phs-card scoping).
  budget <- 100
  files <- read_scss_files()
  total <- sum(vapply(files, function(f) {
    sum(grepl("!important", readLines(f, warn = FALSE), fixed = TRUE))
  }, integer(1)))
  expect_lte(total, budget,
    label = "!important total across inst/sass/"
  )
})

# --- JS module isolation ----------------------------------------------------
test_that("every phs-*.js module has a top-level try/catch safety net", {
  files <- list.files(js_dir, pattern = "^phs-.*\\.js$", full.names = TRUE)
  for (f in files) {
    src <- paste(readLines(f, warn = FALSE), collapse = "\n")
    expect_match(
      src, "\\[phsshiny:",
      info = paste("Missing safety net in", basename(f))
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

# --- Table escaping guard ---------------------------------------------------
# Every table renders through the seam in R/utils_table.R, which escapes
# cell content by default. Passing escape = FALSE anywhere would let a
# free-text column run markup on the page, so no call site may opt out.
test_that("no R source passes escape = FALSE", {
  r_dir <- "../../R"
  skip_if_not(dir.exists(r_dir), "R/ not found at expected path")
  files <- list.files(r_dir, pattern = "\\.R$", full.names = TRUE)
  offenders <- Filter(function(f) {
    src <- paste(readLines(f, warn = FALSE), collapse = "\n")
    grepl("escape\\s*=\\s*FALSE", src)
  }, files)
  expect_length(offenders, 0)
})

# --- Internal link guard ----------------------------------------------------
# Internal link clicks are handled by one delegated listener in the router.
test_that("the router owns internal link clicks", {
  f <- file.path(js_dir, "phs-router.js")
  skip_if_not(file.exists(f), "phs-router.js not found")
  src <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_true(grepl("a[data-phs-link-to]", src, fixed = TRUE))
})

# --- Inline script guard ----------------------------------------------------
# Behaviour lives in the JS modules as delegated listeners, never in an
# inline event handler attribute such as onclick or onchange. An inline
# handler is a script-injection surface and fails under a content security
# policy (a content security policy, the browser rule set a site uses to
# say which scripts may run) that forbids inline script.
test_that("no R source sets an inline event handler attribute", {
  r_dir <- "../../R"
  skip_if_not(dir.exists(r_dir), "R/ not found at expected path")
  files <- list.files(r_dir, pattern = "\\.R$", full.names = TRUE)
  # A word boundary before "on" plus a known handler name shape, rather
  # than any "on[a-z]+ =", so a false match such as "once = TRUE" or
  # "only = TRUE" is not mistaken for an inline handler attribute.
  offenders <- Filter(function(f) {
    src <- paste(readLines(f, warn = FALSE), collapse = "\n")
    grepl("\\bon(click|change|input|load|error|submit|focus|blur|key[a-z]+|mouse[a-z]+)\\s*=", src)
  }, files)
  expect_length(offenders, 0)
})

# --- DT scroll-boundary symmetry -------------------------------------------
# `.phs-table-body` is the single scroll boundary for wide DT tables (see
# `_cards.scss`). Both `phs_table` and `phs_chart(show_data_tab = TRUE)`
# render DT widgets, and both must wrap their DTOutput in this class -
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
    label = "phs_table output wraps DTOutput in .phs-table-body"
  )
})

test_that("phs_chart data tab wraps DTOutput in .phs-table-body", {
  chart <- phs_chart(
    data.frame(x = 1:5, y = 1:5),
    function(data) plot(data$x, data$y),
    title = "T",
    alt_text = "Test chart",
    show_data_tab = TRUE
  )
  html <- htmltools::renderTags(materialise(chart)$ui)$html
  expect_match(html, 'class="[^"]*\\bphs-table-body\\b[^"]*"',
    label = "phs_chart data tab wraps DTOutput in .phs-table-body"
  )
  # The wrapper must live inside the data tab-pane so the scroll
  # boundary is per-tab rather than wrapping the whole card body.
  # Walk the page structure (the DOM, short for Document Object Model,
  # the tree of nested elements a browser builds from HTML) rather than
  # relying on text-order, which htmltools is free to reshuffle.
  doc <- xml2::read_html(paste0("<div>", html, "</div>"))
  data_panes <- xml2::xml_find_all(
    doc, "//div[contains(@class, 'tab-pane') and not(contains(@class, 'show'))]"
  )
  hits <- vapply(data_panes, function(node) {
    length(xml2::xml_find_all(node, ".//*[contains(@class, 'phs-table-body')]")) > 0L
  }, logical(1))
  expect_true(any(hits),
    label = ".phs-table-body sits inside the data tab-pane"
  )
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
    "x",
    id = "x",
    choices = c("a", "b", "c", "d", "e", "f"),
    multiple = TRUE
  )

  filt_html <- htmltools::renderTags(materialise(filt)$ui)$html
  inp_html <- htmltools::renderTags(materialise(inp)$ui)$html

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
      info = paste0("missing on filter:  ", tok)
    )
    expect_match(inp_html, tok,
      info = paste0("missing on input:   ", tok)
    )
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
        "x", "x", "x",
        choices = tree_choices, multiple = TRUE
      ),
      inp = phs_input_select_tree(
        "x",
        id = "x", choices = tree_choices, multiple = TRUE
      )
    ),
    list(
      filt = phs_filter_select(
        "x", "x", "x",
        choices = flat_choices, multiple = TRUE, search = TRUE
      ),
      inp = phs_input_select(
        "x",
        id = "x", choices = flat_choices, multiple = TRUE, search = TRUE
      )
    )
  )

  shared <- c(
    "phs-tree-select", "phs-tree-select-trigger",
    "phs-tree-select-panel", "phs-tree-select-tree"
  )
  for (pair in variants) {
    filt_html <- htmltools::renderTags(materialise(pair$filt)$ui)$html
    inp_html <- htmltools::renderTags(materialise(pair$inp)$ui)$html
    for (tok in shared) {
      expect_match(filt_html, tok,
        info = paste0("missing on filter variant: ", tok)
      )
      expect_match(inp_html, tok,
        info = paste0("missing on input variant: ", tok)
      )
    }
  }
})

# --- bare hex colours -------------------------------------------------------
test_that("component SCSS uses tokens not bare hex colours", {
  files <- list.files(file.path(scss_dir, "components"),
    pattern = "\\.scss$", full.names = TRUE
  )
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
#
# Reading R/*.R files from disk only finds them in a source checkout. An
# installed copy of the package (the tree R CMD check runs tests against)
# keeps no individual source files, only the compiled package, so a guard
# built that way never runs there. Reaching each function through the
# loaded namespace instead works in both trees, because the namespace holds
# every function the package defines regardless of where it was installed
# from, and deparse() rebuilds a function's code from its parsed body
# rather than from stored source text, so it needs no file to read.
#
# The list below is every function defined in R/phs_data_contract.R,
# R/phs_data_contract_check.R, R/phs_data_contract_draft.R,
# R/phs_data_contract_emit.R and R/phs_data_contract_file.R. It is written
# out by hand, rather than discovered from the files, for the same reason
# the functions are reached by name rather than by file. Renaming or
# removing one of these functions without updating the list below fails
# this test loudly (the name will not be found in the namespace), rather
# than letting the function quietly drop out of what gets checked.

contract_function_names <- c(
  # R/phs_data_contract.R
  "phs_data_column", "is_missing_value", "phs_disclosure_control",
  "phs_data_source", "phs_accreditation", "phs_data_metadata",
  "validate_contract_column_name", "phs_data_contract",
  # R/phs_data_contract_check.R
  "check_data_contract", "column_type_matches", "column_is_whole_number",
  "column_is_gyear",
  # R/phs_data_contract_draft.R
  "draft_data_contract", "column_type_prompt", "draft_data_column",
  "r_type_to_contract_type", "propose_grain", "derive_contract_name",
  "compare_data_contracts", "geography_change_severity",
  "column_lookup_changes", "accreditation_rank",
  "accreditation_change_severity",
  # R/phs_data_contract_emit.R
  "write_contract_metadata", "column_to_table_schema_entry",
  "grain_to_primary_key", "disclosure_control_term_value",
  "accreditation_term_value", "build_table_schema_record",
  "sort_json_keys", "contract_as_dataset_record", "source_derivation_entry",
  # R/phs_data_contract_file.R
  "write_data_contract", "read_data_contract", "check_no_blank_answers",
  "contract_path_for", "strip_extension", "yaml_scalar",
  "column_to_yaml_list", "disclosure_to_yaml_list",
  "accreditation_to_yaml_list", "data_source_to_yaml_list",
  "metadata_to_yaml_list", "contract_to_yaml_list", "with_contract_context",
  "column_from_yaml_list", "disclosure_from_yaml_list",
  "accreditation_from_yaml_list", "data_source_from_yaml_list",
  "metadata_from_yaml_list", "contract_from_yaml_list"
)

contract_function_source <- function(name) {
  fn <- get(name, envir = asNamespace("phsshiny"), inherits = FALSE)
  paste(deparse(fn), collapse = "\n")
}

test_that("the contract files do not reach into the user interface packages", {
  for (name in contract_function_names) {
    src <- contract_function_source(name)
    expect_false(grepl("shiny::|bslib::|htmltools::|DT::|plotly::", src),
      info = paste("reaches into the framework:", name)
    )
  }
})

test_that("the contract files do not read configuration or session state", {
  for (name in contract_function_names) {
    src <- contract_function_source(name)
    expect_false(
      grepl(
        "phs_config_get|session\\$userData|getDefaultReactiveDomain",
        src
      ),
      info = paste("reads ambient state:", name)
    )
  }
})

# --- Markdown rendering guard -----------------------------------------------
# Markdown becomes HTML only through render_markdown(), which sanitises
# the result. A second call site would bypass that.
test_that("markdown is rendered only inside utils_content.R", {
  r_dir <- "../../R"
  skip_if_not(dir.exists(r_dir), "R/ not found at expected path")
  files <- setdiff(
    list.files(r_dir, pattern = "\\.R$", full.names = TRUE),
    file.path(r_dir, "utils_content.R")
  )
  offenders <- Filter(function(f) {
    src <- paste(readLines(f, warn = FALSE), collapse = "\n")
    grepl("markdown::|commonmark::", src)
  }, files)
  expect_length(offenders, 0)
})

# --- Busy state timing -------------------------------------------------------
# Shiny's own rule waits 500 milliseconds before fading a recomputing
# output. The package's rule must show the state within 150 milliseconds,
# delay and duration together, and must set the fade token Shiny reads.
# This guards the timing numbers only, not that the fade actually applies
# in a rendered page — the controller's browser check covers that.
test_that("the busy state shows within 150 milliseconds", {
  base <- readLines(file.path(scss_dir, "phs-base.scss"), warn = FALSE)
  expect_true(any(grepl("--shiny-fade-opacity:", base, fixed = TRUE)))
  start <- grep("^\\.recalculating \\{", base)
  expect_length(start, 1L)
  rule <- base[start:(start + 3L)]
  transition <- grep("transition: opacity [0-9]+ms [a-z-]+ [0-9]+ms", rule, value = TRUE)
  expect_length(transition, 1L)
  ms <- as.integer(regmatches(transition, gregexpr("[0-9]+(?=ms)", transition, perl = TRUE))[[1]])
  expect_lte(sum(ms), 150L)
})

# --- Reserved space ----------------------------------------------------------
# A card whose data has not arrived holds its height, so less of the page
# moves when the data does arrive. Which placeholder reserves that height
# matters, because an output that already carries a height of its own
# would be made to shrink by a placeholder that added a second one.
test_that("the placeholder reserves height where the output has none", {
  skeleton <- readLines(
    file.path(scss_dir, "components", "_skeleton.scss"),
    warn = FALSE
  )

  # Splitting on the closing brace gives one rule per piece and splitting
  # each piece on the opening brace separates its selectors from its
  # declarations. A rule nested in the keyframes or the reduced-motion
  # query lands in a piece whose selector part is the at-rule, so it is
  # never mistaken for a top-level rule.
  rules <- strsplit(paste(skeleton, collapse = "\n"), "}", fixed = TRUE)[[1]]
  declares <- function(selector, property) {
    any(vapply(rules, function(rule) {
      parts <- strsplit(rule, "{", fixed = TRUE)[[1]]
      length(parts) >= 2L &&
        grepl(selector, parts[[1]], fixed = TRUE) &&
        grepl(property, paste(parts[-1], collapse = "\n"), fixed = TRUE)
    }, logical(1), USE.NAMES = FALSE))
  }

  # A table and a value output take the height of whatever renders into
  # them, so their placeholders are what reserve it.
  expect_true(declares(".phs-skeleton--table", "min-height"))
  expect_true(declares(".phs-skeleton--kpi", "min-height"))

  # A chart output carries its own height, so a placeholder that added a
  # min-height of its own would make the card shrink when the data
  # arrives. It covers the output's reservation instead.
  expect_false(declares(".phs-skeleton--chart", "min-height"))
  expect_true(declares(".phs-skeleton--chart", "position: absolute"))
  # Both wrappers a chart placeholder can sit in, or the overlay would
  # position itself against the page instead of the card.
  expect_true(declares(".phs-chart-body", "position: relative"))
  expect_true(declares(".phs-chart-output-wrapper", "position: relative"))

  # A fixed height would clip at a narrow viewport or at high zoom, so
  # every reservation is a minimum and the card grows past it.
  expect_false(any(grepl("^\\s*height:", skeleton)))
})

# --- Motion and the busy indicator -------------------------------------------
# The declarations belonging to the rule that opens on `start`, found by
# counting braces, so a nested rule inside a media query is included.
audit_block <- function(lines, start) {
  if (length(start) == 0L || is.na(start)) {
    return(character(0))
  }
  count <- function(line, char) {
    lengths(regmatches(line, gregexpr(char, line, fixed = TRUE)))
  }
  depth <- 0L
  out <- character(0)
  for (i in start:length(lines)) {
    out <- c(out, lines[i])
    depth <- depth + count(lines[i], "{") - count(lines[i], "}")
    if (depth <= 0L && count(lines[i], "{") + count(lines[i], "}") > 0L &&
      i > start) {
      break
    }
  }
  out
}

# The rules in a stylesheet as selector and body pairs, read the way a
# browser reads them rather than line by line. Comments are dropped and
# every run of whitespace becomes one space, so a selector the formatter
# has wrapped across several lines matches exactly as it would written
# on one. Only rules at the top level are returned, which is where every
# rule these tests ask about sits.
audit_rules <- function(lines) {
  lines <- sub("(^|\\s)//.*$", "", lines)
  text <- gsub("\\s+", " ", paste(lines, collapse = " "))
  text <- gsub("/\\*.*?\\*/", "", text, perl = TRUE)
  chars <- strsplit(text, "", fixed = TRUE)[[1]]
  rules <- list()
  depth <- 0L
  start <- 1L
  opened <- NA_integer_
  selector <- ""
  for (i in seq_along(chars)) {
    ch <- chars[[i]]
    if (ch == "{") {
      if (depth == 0L) {
        selector <- trimws(paste(chars[start:(i - 1L)], collapse = ""))
        opened <- i
      }
      depth <- depth + 1L
    } else if (ch == "}") {
      depth <- depth - 1L
      if (depth == 0L) {
        body <- if (i - 1L > opened) paste(chars[(opened + 1L):(i - 1L)], collapse = "") else ""
        rules[[length(rules) + 1L]] <- list(selector = selector, body = body)
        start <- i + 1L
      }
    } else if (ch == ";" && depth == 0L) {
      # A top-level statement such as a variable or an import.
      start <- i + 1L
    }
  }
  rules
}

# The selectors in a selector list, split only on commas outside
# brackets, so a comma inside :has() or :not() does not split one
# selector into two.
audit_selectors <- function(selector_list) {
  chars <- strsplit(selector_list, "", fixed = TRUE)[[1]]
  parts <- character(0)
  depth <- 0L
  current <- ""
  for (ch in chars) {
    if (ch == "(") depth <- depth + 1L
    if (ch == ")") depth <- depth - 1L
    if (ch == "," && depth == 0L) {
      parts <- c(parts, trimws(current))
      current <- ""
    } else {
      current <- paste0(current, ch)
    }
  }
  c(parts, trimws(current))
}

# The first rule with a selector that begins with `selector`, or exactly
# equals it when `exact` is set. NULL when there is none.
audit_rule <- function(rules, selector, exact = FALSE) {
  for (rule in rules) {
    parts <- audit_selectors(rule$selector)
    hit <- if (exact) parts == selector else startsWith(parts, selector)
    if (any(hit)) {
      return(list(selector = parts[hit][[1]], body = rule$body))
    }
  }
  NULL
}

test_that("placeholder and busy animations stop for a reader who asks for less motion", {
  # Movement that cannot be switched off is a barrier for readers with
  # vestibular conditions, and the operating system setting is how they
  # ask for less of it (WCAG 2.3.3).
  for (file in c(file.path("components", "_skeleton.scss"), "phs-base.scss")) {
    lines <- readLines(file.path(scss_dir, file), warn = FALSE)
    start <- grep("@media (prefers-reduced-motion: reduce)", lines, fixed = TRUE)
    expect_gt(length(start), 0L, label = paste("reduced motion rule in", file))
    block <- unlist(lapply(start, function(i) audit_block(lines, i)))
    expect_true(any(grepl("animation", block)), label = paste("animation handled in", file))
  }
})

test_that("a recomputing card shows a moving indicator driven by its busy state", {
  # The fade alone reads as a styling choice rather than as work under
  # way, so a recomputing card also shows a moving bar. It is keyed on
  # aria-busy, the attribute a screen reader hears, so the two cannot
  # disagree about which cards are busy.
  base <- audit_rules(readLines(file.path(scss_dir, "phs-base.scss"), warn = FALSE))
  bar <- audit_rule(base, "@mixin phs-busy-bar", exact = TRUE)$body
  expect_true(grepl("phs-busy-slide", bar, fixed = TRUE))

  # Shown within the same 150 milliseconds as the fade.
  appear <- regmatches(
    bar, regexpr("animation: phs-busy-appear [0-9]+ms [a-z-]+ [0-9]+ms", bar)
  )
  expect_length(appear, 1L)
  ms <- as.integer(regmatches(appear, gregexpr("[0-9]+(?=ms)", appear, perl = TRUE))[[1]])
  expect_lte(sum(ms[1:2]), 150L)

  uses_bar <- function(selector) {
    rule <- audit_rule(base, selector)
    !is.null(rule) && grepl("@include phs-busy-bar", rule$body, fixed = TRUE)
  }

  # A KPI card is a single figure, so its bar runs along the card's edge.
  expect_true(uses_bar('.phs-kpi-card[aria-busy="true"]'))

  # A table or chart card has a header above its content, so the bar runs
  # along the top of the content, directly above what is changing, which
  # keeps it plainly attached to one card when cards are stacked.
  expect_true(uses_bar('.phs-card--table[aria-busy="true"] > .card-body'))
  expect_true(uses_bar('.phs-card--chart[aria-busy="true"] .phs-chart-output-wrapper'))
  expect_true(uses_bar('.phs-card--chart[aria-busy="true"] .phs-chart-tab-content'))

  # A chart's hidden data tab keeps its placeholder until first opened, so
  # a tabbed chart is judged by the tab in view, or its bar would never
  # show.
  tabbed <- audit_rule(base, '.phs-card--chart[aria-busy="true"] .phs-chart-tab-content')
  expect_true(grepl(
    ":not(:has(.tab-pane.active .phs-skeleton))", tabbed$selector,
    fixed = TRUE
  ))

  # The bar is positioned against the element it runs along, so each has
  # to be a positioning context.
  kpi <- audit_rules(readLines(file.path(scss_dir, "components", "_kpi.scss"), warn = FALSE))
  expect_true(grepl(
    "position: relative", audit_rule(kpi, ".phs-kpi-card", exact = TRUE)$body,
    fixed = TRUE
  ))
  for (anchor in c(".phs-card--table > .card-body", ".phs-chart-tab-content")) {
    expect_true(
      grepl("position: relative", audit_rule(base, anchor, exact = TRUE)$body, fixed = TRUE),
      label = paste(anchor, "is a positioning context")
    )
  }
})

test_that("an empty caption header takes no space", {
  # bslib gives every card header a minimum height and the package gives
  # it a bottom margin, so a filter caption header with nothing to say
  # would hold a band of empty space between the title and the content.
  card <- readLines(file.path(scss_dir, "components", "_data-card.scss"), warn = FALSE)
  start <- grep("&:has(.phs-chart-caption-slot:empty),", card, fixed = TRUE)
  expect_length(start, 1L)
  block <- audit_block(card, start)
  expect_true(any(grepl("min-height: 0", block, fixed = TRUE)))
  expect_true(any(grepl("margin-bottom: 0", block, fixed = TRUE)))
})

test_that("the paging strip's bars keep their own size", {
  # They carry the general bar class as well as their own, so their rules
  # have to come after it in the file or the general bar's height and
  # width win and the strip reserves far less than the table's own.
  skeleton <- readLines(
    file.path(scss_dir, "components", "_skeleton.scss"),
    warn = FALSE
  )
  bar <- grep("^\\.phs-skeleton-cell \\{", skeleton)
  pager <- grep("^\\.phs-skeleton-pager-(info|buttons) \\{", skeleton)
  expect_length(bar, 1L)
  expect_length(pager, 2L)
  expect_true(all(pager > bar))
})

test_that("the placeholder header shows no loose sort arrows", {
  # The placeholder borrows the sortable header class for its padding, but
  # the arrows that class draws are positioned by DataTables' stylesheet,
  # which does not reach the placeholder, so they are switched off there.
  skeleton <- readLines(
    file.path(scss_dir, "components", "_skeleton.scss"),
    warn = FALSE
  )
  start <- grep("thead th.sorting::before,", skeleton, fixed = TRUE)
  expect_length(start, 1L)
  expect_true(any(grepl("content: none", skeleton[start:(start + 3L)], fixed = TRUE)))
})

test_that("the stylesheet never sets text in capitals", {
  # A word set in capitals loses the shape a reader recognises it by and
  # takes longer to read, so a heading earns its place in the hierarchy
  # through size, weight and colour instead. Rules are read
  # through audit_rules() so a declaration nested inside another rule is
  # found as part of that rule's body.
  for (file in read_scss_files()) {
    rules <- audit_rules(readLines(file, warn = FALSE))
    offenders <- vapply(rules, function(rule) {
      if (grepl("text-transform\\s*:\\s*uppercase", rule$body)) rule$selector else ""
    }, character(1))
    offenders <- offenders[nzchar(offenders)]
    if (length(offenders) > 0L) {
      fail(paste0(
        "text-transform: uppercase in ", basename(file), " under ",
        paste(offenders, collapse = " / "),
        ". Distinguish text by size, weight and colour instead."
      ))
    } else {
      succeed()
    }
  }
})
