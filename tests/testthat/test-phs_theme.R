test_that("phs_theme() returns a bs_theme object", {
  theme <- phs_theme()
  expect_s3_class(theme, "bs_theme")
})

test_that("phs_theme() uses default preset", {
  theme <- phs_theme()
  # Check that theme has expected properties
  expect_true(inherits(theme, "bs_theme"))
  expect_false(is.null(theme))
})

test_that("phs_theme() validates preset", {
  expect_error(
    phs_theme(preset = "invalid"),
    "preset"
  )
})

test_that("phs_theme() rejects a non-character brand", {
  expect_error(
    phs_theme(brand = 123),
    "brand"
  )
})

test_that("phs_theme() rejects a non-scalar preset", {
  expect_error(
    phs_theme(preset = c("phs", "phs-dark")),
    "preset"
  )
})

test_that("phs_theme() handles custom brand file", {
  # Create temporary brand file
  temp_brand <- tempfile(fileext = ".yml")
  writeLines(
    c(
      "yamlmeta:",
      "  name: Test Brand",
      "color:",
      "  palette:",
      "    test-primary: '#000000'",
      "    test-white: '#ffffff'",
      "  primary: test-primary",
      "  secondary: test-primary",
      "  bg: test-white",
      "  fg: test-primary",
      "  success: test-primary",
      "  warning: test-primary",
      "  danger: test-primary",
      "  info: test-primary",
      "typography:",
      "  base:",
      "    family: Arial",
      "  heading:",
      "    family: Arial"
    ),
    temp_brand
  )

  theme <- phs_theme(brand = temp_brand)
  expect_s3_class(theme, "bs_theme")

  # Clean up
  unlink(temp_brand)
})

test_that("phs_theme() finds default brand file", {
  # Should work when package is installed or loaded
  theme <- phs_theme()
  expect_s3_class(theme, "bs_theme")
  expect_false(is.null(theme))
})

test_that("phs_theme() with phs-dark preset returns bs_theme", {
  theme <- phs_theme(preset = "phs-dark")
  expect_s3_class(theme, "bs_theme")
})

test_that("phs_theme() resolves primary to PHS purple hex", {
  theme <- phs_theme()

  # Extract the primary colour from the theme's Sass defaults
  # bs_theme stores colour values that we can retrieve
  theme_defaults <- bslib::bs_get_variables(theme, "primary")
  expect_match(theme_defaults, "(?i)#3[Ff]3685")
})

test_that("phs_theme() resolves base font from SCSS", {
  theme <- phs_theme()

  # Font families are set in the theme; verify base_font was set
  base_font_var <- bslib::bs_get_variables(theme, "font-family-base")
  expect_true(grepl("Source Sans", base_font_var, ignore.case = TRUE))
})

test_that("phs_theme() caching populates phs_theme_env", {
  # Clear cache
  rm(
    list = ls(envir = phsshiny:::phs_theme_env),
    envir = phsshiny:::phs_theme_env
  )

  # First call should populate cache
  theme <- phs_theme()
  expect_false(is.null(phsshiny:::phs_theme_env$parsed_scss))
})

test_that("phs_theme() second call reuses cached parse", {
  # Clear and call once to populate

  rm(
    list = ls(envir = phsshiny:::phs_theme_env),
    envir = phsshiny:::phs_theme_env
  )
  phs_theme()

  # Capture the cached object reference
  cached_ref <- phsshiny:::phs_theme_env$parsed_scss

  # Second call should not change the cached object
  phs_theme()
  expect_identical(phsshiny:::phs_theme_env$parsed_scss, cached_ref)
})

test_that("YAML fallback tokens are correctly extracted from custom brand file", {
  # Create a minimal brand YAML
  temp_brand <- tempfile(fileext = ".yml")
  on.exit(unlink(temp_brand), add = TRUE)

  writeLines(c(
    "color:",
    "  palette:",
    "    test-primary: '#112233'",
    "    test-white: '#ffffff'",
    "    test-dark: '#333333'",
    "  primary: test-primary",
    "  secondary: test-primary",
    "  bg: test-white",
    "  fg: test-dark",
    "  success: test-primary",
    "  warning: test-primary",
    "  danger: test-primary",
    "  info: test-primary",
    "typography:",
    "  base:",
    "    family: Roboto",
    "  headings:",
    "    family: Roboto"
  ), temp_brand)

  brand_data <- yaml::read_yaml(temp_brand)
  tokens <- phsshiny:::extract_theme_tokens_from_yaml(brand_data)

  expect_equal(tokens$primary, "#112233")
  expect_equal(tokens$bg, "#FFFFFF")
  expect_equal(tokens$base_font_name, "Roboto")
  expect_equal(tokens$heading_font_name, "Roboto")

  # Verify build_phs_theme works with these tokens
  theme <- phsshiny:::build_phs_theme(tokens)
  expect_s3_class(theme, "bs_theme")
})
