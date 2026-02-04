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
    "Invalid preset"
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
