# Test theme mode functions

# ============================================================================
# phs_theme_mode_selector tests
# ============================================================================

test_that("phs_theme_mode_selector creates valid UI element", {
  selector <- phs_theme_mode_selector()

  expect_s3_class(selector, "shiny.tag")
})

test_that("phs_theme_mode_selector accepts custom id", {
  selector <- phs_theme_mode_selector(id = "my_theme_mode")
  selector_html <- as.character(selector)

  # The custom ID appears in the selector
  expect_true(grepl("my_theme_mode", selector_html))

  # The options panel ID is derived from the selector ID
  expect_true(grepl("phs-theme-options-my_theme_mode", selector_html, fixed = TRUE))
})

test_that("phs_theme_mode_selector creates nested submenu structure", {
  selector <- phs_theme_mode_selector()
  selector_html <- as.character(selector)

  # Toggle button attributes
  expect_true(grepl("data-phs-theme-toggle",          selector_html, fixed = TRUE))
  expect_true(grepl('aria-expanded="false"',          selector_html, fixed = TRUE))
  expect_true(grepl("aria-controls",                  selector_html, fixed = TRUE))
  expect_true(grepl("phs-theme-current-label",        selector_html, fixed = TRUE))
  expect_true(grepl("Theme mode selection control",   selector_html, fixed = TRUE))
  expect_true(grepl("aria-haspopup",                  selector_html, fixed = TRUE))

  # Options panel hidden by default
  expect_true(grepl("phs-theme-options", selector_html, fixed = TRUE))
  expect_true(grepl("d-none",            selector_html, fixed = TRUE))

  # Three options present via data-phs-theme-value attribute
  expect_true(grepl('data-phs-theme-value="light"', selector_html, fixed = TRUE))
  expect_true(grepl('data-phs-theme-value="dark"',  selector_html, fixed = TRUE))
  expect_true(grepl('data-phs-theme-value="auto"',  selector_html, fixed = TRUE))

  # Correct ARIA for option buttons
  expect_true(grepl("menuitemradio", selector_html, fixed = TRUE))
  expect_true(grepl("aria-checked",  selector_html, fixed = TRUE))

  # Old radio/segmented-control structure must NOT be present
  expect_false(grepl("btn-check", selector_html, fixed = TRUE))
  expect_false(grepl("btn-group", selector_html, fixed = TRUE))
})

test_that("phs_theme_mode_selector includes icons", {
  selector <- phs_theme_mode_selector()
  selector_html <- as.character(selector)

  # Check for icon references (bsicons)
  expect_true(grepl("bi-sun|sun", selector_html, ignore.case = TRUE))
  expect_true(grepl("bi-moon|moon", selector_html, ignore.case = TRUE))
})

# ============================================================================
# htmlDependency attachment tests
# ============================================================================

test_that("phs_theme_mode_selector has JS dependency attached", {
  selector <- phs_theme_mode_selector()

  # Extract attached dependencies
  deps <- htmltools::htmlDependencies(selector)

  # Should have at least one dependency
  expect_true(length(deps) >= 1)

  # Find the theme mode dependency by name
  dep_names <- vapply(deps, function(d) d$name, character(1))
  expect_true("phs-theme-mode" %in% dep_names)
})

test_that("phs_theme_mode_selector dependency includes JS script", {
  selector <- phs_theme_mode_selector()
  deps <- htmltools::htmlDependencies(selector)

  # Get the theme mode dependency
  tm_dep <- Filter(function(d) d$name == "phs-theme-mode", deps)[[1]]

  # Check that it references the JS file
  expect_true("phs-theme-mode.js" %in% tm_dep$script)
})

test_that("rendered selector emits script tag for theme mode JS", {
  selector <- phs_theme_mode_selector()
  rendered <- htmltools::renderTags(selector)

  # Dependencies are in rendered$dependencies, not $head
  dep_html <- htmltools::renderDependencies(rendered$dependencies)
  expect_true(grepl("phs-theme-mode", dep_html))
})

# ============================================================================
# phs_get_theme_mode tests
# ============================================================================

test_that("phs_get_theme_mode returns light by default", {
  mock_input <- list()
  mode <- phs_get_theme_mode(mock_input)
  expect_equal(mode, "light")
})

test_that("phs_get_theme_mode handles all three modes", {
  # Light
  expect_equal(phs_get_theme_mode(list(phs_theme_mode = "light")), "light")

  # Dark
  expect_equal(phs_get_theme_mode(list(phs_theme_mode = "dark")), "dark")

  # Auto
  expect_equal(phs_get_theme_mode(list(phs_theme_mode = "auto")), "auto")
})

test_that("phs_get_theme_mode returns light for invalid values", {
  mock_input <- list(phs_theme_mode = TRUE)
  expect_equal(phs_get_theme_mode(mock_input), "light")

  mock_input <- list(phs_theme_mode = "invalid")
  expect_equal(phs_get_theme_mode(mock_input), "light")
})

test_that("phs_get_theme_mode uses custom id", {
  mock_input <- list(my_mode = "dark")
  mode <- phs_get_theme_mode(mock_input, id = "my_mode")
  expect_equal(mode, "dark")
})

# ============================================================================
# File existence tests
# ============================================================================

test_that("phs-theme-modes.scss file exists", {
  scss_file <- system.file("sass", "phs-theme-modes.scss", package = "phsshiny")
  expect_true(file.exists(scss_file))
})

test_that("phs-theme-mode.js file exists", {
  js_file <- system.file("www/js", "phs-theme-mode.js", package = "phsshiny")
  expect_true(file.exists(js_file))
})

# ============================================================================
# Theme integration tests
# ============================================================================

test_that("phs_theme includes theme mode support", {
  theme <- phs_theme()
  expect_s3_class(theme, "bs_theme")
})

# ============================================================================
# SCSS content tests
# ============================================================================

test_that("theme modes SCSS defines required CSS variables", {
  scss_file <- system.file("sass", "phs-theme-modes.scss", package = "phsshiny")
  scss_content <- readLines(scss_file)
  scss_text <- paste(scss_content, collapse = "\n")

  # Check for key CSS custom properties
  expect_true(grepl("--phs-color-bg", scss_text))
  expect_true(grepl("--phs-color-fg", scss_text))
  expect_true(grepl("--phs-color-primary", scss_text))
  expect_true(grepl("--phs-color-surface", scss_text))
  expect_true(grepl("--phs-color-border", scss_text))

  # Check for dark mode mixin
  expect_true(grepl("phs-dark-mode-colors", scss_text))

  # Check for system preference detection
  expect_true(grepl("prefers-color-scheme: dark", scss_text))
})

# ============================================================================
# JavaScript content tests
# ============================================================================

test_that("theme mode JS supports 3 modes", {
  js_file <- system.file("www/js", "phs-theme-mode.js", package = "phsshiny")
  js_content <- readLines(js_file)
  js_text <- paste(js_content, collapse = "\n")

  # Check for PHSThemeMode API
  expect_true(grepl("PHSThemeMode", js_text))
  expect_true(grepl("setMode", js_text))
  expect_true(grepl("getMode", js_text))

  # Check for localStorage persistence
  expect_true(grepl("localStorage", js_text))

  # Check for all three modes (light, dark, auto)
  expect_true(grepl("light", js_text))
  expect_true(grepl("dark", js_text))
  expect_true(grepl("auto", js_text))

  # Check for single source of truth for resolved theme
  expect_true(grepl("data-phs-resolved-theme", js_text))

  # Check for nested submenu JS functions and attributes
  expect_true(grepl("syncThemeCurrentLabel",             js_text))
  expect_true(grepl("setupThemeSelectors",               js_text))
  expect_true(grepl("phs-theme-options",                 js_text))
  expect_true(grepl("data-phs-theme-toggle",             js_text))
  # aria-label is kept in sync by syncThemeCurrentLabel()
  expect_true(grepl("Theme mode selection control",      js_text, fixed = TRUE))
  expect_true(grepl("aria-label",                        js_text, fixed = TRUE))
})

test_that("theme mode JS defaults to light mode", {
  js_file <- system.file("www/js", "phs-theme-mode.js", package = "phsshiny")
  js_content <- paste(readLines(js_file), collapse = "\n")

  # getStoredMode() should return "light" as the default, not "auto"
  expect_true(grepl('return "light"', js_content))
  expect_false(grepl('return "auto"', js_content))
})
